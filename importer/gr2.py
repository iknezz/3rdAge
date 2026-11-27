import argparse
import hashlib
import json
import subprocess
import sys
from dataclasses import dataclass, field
from pathlib import Path

import numpy as np

import ddt
from bar import DEFAULT_EXTRACT_DIR, OUT_DIR, ArchiveSet, BarError, is_safe
from granny import build
from locate import find_install

STAGING = OUT_DIR / "granny" / "staging"
DEFAULT_GLTF_DIR = DEFAULT_EXTRACT_DIR / "gltf"
DEFAULT_FPS = 30.0

FLOAT, UINT32, UINT16, UINT8 = 5126, 5125, 5123, 5121
ARRAY_BUFFER, ELEMENT_ARRAY_BUFFER = 34962, 34963
COMPONENT_DTYPES = {FLOAT: np.float32, UINT32: np.uint32, UINT16: np.uint16, UINT8: np.uint8}
TYPE_WIDTHS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


class GrannyError(Exception):
    pass


def quaternion_to_matrix(q):
    x, y, z, w = q / np.linalg.norm(q)
    return np.array([
        [1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
        [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
        [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)],
    ])


def matrix_to_quaternion(m):
    trace = m[0, 0] + m[1, 1] + m[2, 2]
    if trace > 0:
        s = 2.0 * np.sqrt(trace + 1.0)
        q = [(m[2, 1] - m[1, 2]) / s, (m[0, 2] - m[2, 0]) / s, (m[1, 0] - m[0, 1]) / s, 0.25 * s]
    elif m[0, 0] > m[1, 1] and m[0, 0] > m[2, 2]:
        s = 2.0 * np.sqrt(1.0 + m[0, 0] - m[1, 1] - m[2, 2])
        q = [0.25 * s, (m[0, 1] + m[1, 0]) / s, (m[0, 2] + m[2, 0]) / s, (m[2, 1] - m[1, 2]) / s]
    elif m[1, 1] > m[2, 2]:
        s = 2.0 * np.sqrt(1.0 + m[1, 1] - m[0, 0] - m[2, 2])
        q = [(m[0, 1] + m[1, 0]) / s, 0.25 * s, (m[1, 2] + m[2, 1]) / s, (m[0, 2] - m[2, 0]) / s]
    else:
        s = 2.0 * np.sqrt(1.0 + m[2, 2] - m[0, 0] - m[1, 1])
        q = [(m[0, 2] + m[2, 0]) / s, (m[1, 2] + m[2, 1]) / s, 0.25 * s, (m[1, 0] - m[0, 1]) / s]
    q = np.array(q)
    return q / np.linalg.norm(q)


@dataclass
class Conversion:
    linear: np.ndarray
    scale: float = 1.0

    @classmethod
    def from_art_tool(cls, art, reference_units=None):
        if not art or not all(art.get(key) for key in ("RightVector", "UpVector", "BackVector")):
            return cls(np.eye(3))
        linear = np.array([art["RightVector"], art["UpVector"], art["BackVector"]], dtype=np.float64)
        if not np.allclose(linear @ linear.T, np.eye(3), atol=1e-4):
            raise GrannyError(f"art tool basis is not orthonormal: {linear.tolist()}")
        units = art.get("UnitsPerMeter") or 0.0
        scale = reference_units / units if reference_units and units else 1.0
        return cls(linear, scale)

    def points(self, values):
        return np.asarray(values, dtype=np.float64) @ self.linear.T * self.scale

    def directions(self, values):
        return np.asarray(values, dtype=np.float64) @ self.linear.T

    def quaternions(self, values):
        values = np.atleast_2d(np.asarray(values, dtype=np.float64))
        return np.array([matrix_to_quaternion(self.linear @ quaternion_to_matrix(q) @ self.linear.T) for q in values])

    def scale_shear(self, matrices):
        matrices = np.asarray(matrices, dtype=np.float64).reshape(-1, 3, 3)
        return self.linear @ matrices @ self.linear.T

    def inverse_bind(self, flat):
        left = np.eye(4)
        left[:3, :3] = self.linear / self.scale
        right = np.eye(4)
        right[:3, :3] = self.linear.T * self.scale
        return (left @ np.asarray(flat, dtype=np.float64).reshape(4, 4) @ right).reshape(16)


@dataclass
class Bone:
    name: str
    parent: int
    translation: np.ndarray
    rotation: np.ndarray
    scale: np.ndarray
    inverse_bind: np.ndarray


@dataclass
class Primitive:
    material: str | None
    indices: np.ndarray


@dataclass
class Mesh:
    name: str
    positions: np.ndarray
    normals: np.ndarray | None
    uvs: np.ndarray | None
    joints: np.ndarray
    weights: np.ndarray
    primitives: list = field(default_factory=list)
    winding_flipped: bool = False


@dataclass
class Model:
    name: str
    source: str
    bones: list
    meshes: list
    units_per_meter: float | None
    basis: dict


def granny_dll(root):
    path = Path(root) / "granny2.dll"
    if not path.is_file():
        raise GrannyError(f"granny2.dll not found in {root}")
    return path


def stage(entry):
    STAGING.mkdir(parents=True, exist_ok=True)
    digest = hashlib.sha1(entry.key.encode("utf-8")).hexdigest()[:12]
    target = STAGING / f"{digest}_{entry.path.rsplit('/', 1)[-1]}"
    data = entry.read()
    if not target.is_file() or target.stat().st_size != len(data):
        target.write_bytes(data)
    return target


def run_helper(root, *arguments):
    try:
        exe = build.build(quiet=True)
    except RuntimeError as error:
        raise GrannyError(str(error)) from None
    result = subprocess.run([str(exe), str(granny_dll(root)), *map(str, arguments)], capture_output=True, text=True)
    if result.returncode != 0:
        raise GrannyError((result.stderr or result.stdout).strip() or f"helper exited with {result.returncode}")
    return result.stdout


def resolve(document):
    objects = {}

    def collect(node):
        if isinstance(node, dict):
            if "$id" in node:
                objects[node["$id"]] = node
            for value in node.values():
                collect(value)
        elif isinstance(node, list):
            for value in node:
                collect(value)

    def link(node):
        if isinstance(node, dict):
            for key, value in list(node.items()):
                if isinstance(value, dict) and set(value) == {"$ref"}:
                    node[key] = objects[value["$ref"]]
                else:
                    link(value)
        elif isinstance(node, list):
            for index, value in enumerate(node):
                if isinstance(value, dict) and set(value) == {"$ref"}:
                    node[index] = objects[value["$ref"]]
                else:
                    link(value)

    collect(document)
    link(document)
    return document


def dump(root, entry):
    source = stage(entry)
    target = source.with_suffix(".dump.json")
    run_helper(root, "dump", source, target)
    return resolve(json.loads(target.read_text(encoding="utf-8")))


def sample(root, model_entry, anim_entry, fps=DEFAULT_FPS, model_index=0, anim_index=0):
    model_file = stage(model_entry)
    anim_file = stage(anim_entry)
    target = STAGING / f"{model_file.stem}__{anim_file.stem}.sample.json"
    run_helper(root, "sample", model_file, anim_file, model_index, anim_index, fps, target)
    return json.loads(target.read_text(encoding="utf-8"))


def rest_transform(transform, conversion):
    flags = transform["flags"]
    translation = np.array(transform["position"] if flags & 1 else [0.0, 0.0, 0.0])
    rotation = np.array(transform["orientation"] if flags & 2 else [0.0, 0.0, 0.0, 1.0])
    scale_shear = np.array(transform["scale_shear"] if flags & 4 else np.eye(3).reshape(9))
    scale = np.diagonal(conversion.scale_shear(scale_shear)[0])
    return conversion.points(translation), conversion.quaternions(rotation)[0], scale


def column(layout, rows, name):
    names = [member[0] for member in layout]
    if name not in names:
        return None, None
    index = names.index(name)
    return np.array([row[index] for row in rows], dtype=np.float64), layout[index][1]


def diffuse_texture(material):
    if not material:
        return None
    texture = material.get("Texture")
    if texture and texture.get("FromFileName"):
        return texture["FromFileName"]
    for slot in material.get("Maps") or []:
        if "diffuse" in (slot.get("Usage") or "").lower():
            found = diffuse_texture(slot.get("Map"))
            if found:
                return found
    for slot in material.get("Maps") or []:
        found = diffuse_texture(slot.get("Map"))
        if found:
            return found
    return None


def read_mesh(mesh, bone_lookup, conversion):
    vertex_data = mesh["PrimaryVertexData"]
    layout, rows = vertex_data["Vertices"]["$layout"], vertex_data["Vertices"]["rows"]
    positions, _ = column(layout, rows, "Position")
    normals, _ = column(layout, rows, "Normal")
    uvs, _ = column(layout, rows, "TextureCoordinates0")
    weights, weight_type = column(layout, rows, "BoneWeights")
    palette_indices, _ = column(layout, rows, "BoneIndices")
    bindings = [binding["BoneName"] for binding in mesh.get("BoneBindings") or []]
    missing = [name for name in bindings if name not in bone_lookup]
    if missing:
        raise GrannyError(f"mesh {mesh['Name']!r} binds bones the skeleton lacks: {missing}")
    palette = np.array([bone_lookup[name] for name in bindings] or [0])
    count = len(rows)
    if weights is None or palette_indices is None:
        joints = np.zeros((count, 4), dtype=np.int64)
        joints[:, 0] = palette[0]
        weights = np.zeros((count, 4))
        weights[:, 0] = 1.0
    else:
        if weight_type in (12, 14):
            weights = weights / 255.0
        totals = weights.sum(axis=1, keepdims=True)
        empty = totals[:, 0] <= 0
        weights[empty] = [1.0, 0.0, 0.0, 0.0]
        totals[empty] = 1.0
        weights = weights / totals
        joints = palette[palette_indices.astype(np.int64)]
        joints[weights == 0] = 0
    topology = mesh["PrimaryTopology"]
    flat = np.array(topology.get("Indices16") or topology.get("Indices") or [], dtype=np.int64)
    triangles = flat.reshape(-1, 3)
    positions = conversion.points(positions)
    normals = conversion.directions(normals) if normals is not None else None
    flipped = False
    if normals is not None and len(triangles):
        a, b, c = positions[triangles[:, 0]], positions[triangles[:, 1]], positions[triangles[:, 2]]
        face = np.cross(b - a, c - a)
        vertex = normals[triangles[:, 0]] + normals[triangles[:, 1]] + normals[triangles[:, 2]]
        if np.mean(np.einsum("ij,ij->i", face, vertex) > 0) < 0.5:
            triangles = triangles[:, [0, 2, 1]]
            flipped = True
    material_bindings = mesh.get("MaterialBindings") or []
    primitives = []
    groups = topology.get("Groups") or [{"MaterialIndex": 0, "TriFirst": 0, "TriCount": len(triangles)}]
    for group in groups:
        index = group["MaterialIndex"]
        material = material_bindings[index]["Material"] if index < len(material_bindings) else None
        part = triangles[group["TriFirst"]:group["TriFirst"] + group["TriCount"]]
        primitives.append(Primitive(diffuse_texture(material), part.reshape(-1)))
    return Mesh(mesh["Name"], positions, normals, uvs, joints, weights, primitives, flipped)


def read_model(document, model_index=0):
    info = document["file_info"]
    models = info.get("Models") or []
    if model_index >= len(models):
        raise GrannyError(f"file has {len(models)} models, index {model_index} requested")
    model = models[model_index]
    skeleton = model["Skeleton"]
    art = info.get("ArtToolInfo") or {}
    conversion = Conversion.from_art_tool(art)
    bones = []
    for bone in skeleton["Bones"]:
        translation, rotation, scale = rest_transform(bone["Transform"], conversion)
        inverse = conversion.inverse_bind(bone["InverseWorldTransform"])
        bones.append(Bone(bone["Name"], bone["ParentIndex"], translation, rotation, scale, inverse))
    lookup = {bone.name: index for index, bone in enumerate(bones)}
    meshes = [read_mesh(binding["Mesh"], lookup, conversion) for binding in model.get("MeshBindings") or []]
    basis = {key: art.get(key) for key in ("RightVector", "UpVector", "BackVector", "Origin")}
    return Model(model["Name"], info.get("FromFileName") or "", bones, meshes, art.get("UnitsPerMeter"), basis)


def texture_archive_path(source):
    text = source.replace("\\", "/")
    marker = text.lower().find("/art/")
    relative = text[marker + 5:] if marker >= 0 else text.rsplit("/", 1)[-1]
    return "art/" + relative


def find_texture(archive_set, source):
    path = texture_archive_path(source)
    entry = archive_set.get(path)
    if entry is None:
        matches = archive_set.glob("*/" + path.rsplit("/", 1)[-1].lower())
        entry = matches[0] if len(matches) == 1 else None
    return entry


def continuous_quaternions(quaternions):
    result = quaternions.copy()
    for index in range(1, len(result)):
        if np.dot(result[index - 1], result[index]) < 0:
            result[index] = -result[index]
    return result


@dataclass
class Clip:
    name: str
    times: np.ndarray
    channels: dict


def clip_from_samples(name, samples, model, retime_to=None):
    bone_index = {bone.name: index for index, bone in enumerate(model.bones)}
    sample_bones = samples["bones"]
    frames = np.array(samples["frames"], dtype=np.float64)
    times = np.array(samples["times"], dtype=np.float64)
    if retime_to and samples["duration"] > 0:
        times = times * (retime_to / samples["duration"])
    conversion = Conversion.from_art_tool(samples.get("anim_art_tool"), model.units_per_meter)
    channels = {}
    for track in samples["tracks"]:
        if track not in bone_index or track not in sample_bones:
            continue
        column_index = sample_bones.index(track)
        data = frames[:, column_index, :]
        translation = conversion.points(data[:, 0:3])
        rotation = continuous_quaternions(conversion.quaternions(data[:, 3:7]))
        scale = np.diagonal(conversion.scale_shear(data[:, 7:16]), axis1=1, axis2=2)
        channels[bone_index[track]] = (times, translation, rotation, scale)
    return channels


def layered_clip(name, sample_list, model):
    base_duration = sample_list[0]["duration"]
    channels = {}
    for position, samples in enumerate(sample_list):
        layer = clip_from_samples(name, samples, model, retime_to=base_duration if position else None)
        for bone, channel in layer.items():
            channels.setdefault(bone, channel)
    return Clip(name, np.array(sample_list[0]["times"]), channels)


class GltfBuilder:
    def __init__(self, generator):
        self.doc = {
            "asset": {"version": "2.0", "generator": generator},
            "scene": 0,
            "scenes": [{"nodes": []}],
            "nodes": [],
            "meshes": [],
            "materials": [],
            "textures": [],
            "images": [],
            "samplers": [{"magFilter": 9729, "minFilter": 9987, "wrapS": 10497, "wrapT": 10497}],
            "skins": [],
            "animations": [],
            "accessors": [],
            "bufferViews": [],
            "buffers": [],
        }
        self.blob = bytearray()

    def view(self, data, target=None):
        while len(self.blob) % 4:
            self.blob.append(0)
        view = {"buffer": 0, "byteOffset": len(self.blob), "byteLength": len(data)}
        if target:
            view["target"] = target
        self.blob.extend(data)
        self.doc["bufferViews"].append(view)
        return len(self.doc["bufferViews"]) - 1

    def accessor(self, array, component, kind, target=None, bounds=False):
        array = np.ascontiguousarray(array, dtype=COMPONENT_DTYPES[component])
        width = TYPE_WIDTHS[kind]
        count = array.size // width
        accessor = {"bufferView": self.view(array.tobytes(), target), "componentType": component,
                    "count": count, "type": kind}
        if bounds:
            shaped = array.reshape(count, width).astype(np.float64)
            accessor["min"] = shaped.min(axis=0).tolist()
            accessor["max"] = shaped.max(axis=0).tolist()
        self.doc["accessors"].append(accessor)
        return len(self.doc["accessors"]) - 1

    def save(self, gltf_path):
        bin_path = gltf_path.with_suffix(".bin")
        self.doc["buffers"] = [{"uri": bin_path.name, "byteLength": len(self.blob)}]
        for key in ("meshes", "materials", "textures", "images", "skins", "animations"):
            if not self.doc[key]:
                del self.doc[key]
        if "textures" not in self.doc:
            self.doc.pop("samplers", None)
        bin_path.write_bytes(bytes(self.blob))
        gltf_path.write_text(json.dumps(self.doc, indent=1), encoding="utf-8")


def rig_id(model):
    names = [bone.name for bone in model.bones]
    pairs = sorted(f"{bone.name}\t{names[bone.parent] if bone.parent >= 0 else ''}" for bone in model.bones)
    return "rig_" + hashlib.sha1("\n".join(pairs).encode("utf-8")).hexdigest()[:10]


def tracks(root, anim_entry, anim_index=0):
    source = stage(anim_entry)
    target = source.with_suffix(".tracks.json")
    run_helper(root, "tracks", source, anim_index, target)
    return json.loads(target.read_text(encoding="utf-8"))


def preview_textures(archive_set, out_dir):
    def texture_for(source):
        entry = find_texture(archive_set, source)
        if entry is None:
            return None
        image_rel = "textures/" + Path(entry.path).with_suffix(".png").name
        image_path = out_dir / image_rel
        image_path.parent.mkdir(parents=True, exist_ok=True)
        info, image = ddt.decode(entry.read())
        image.convert("RGB").save(image_path)
        return {"uri": image_rel, "name": entry.path, "alpha": info.alpha_type}
    return texture_for


def add_material(builder, source, texture_for, cache):
    if source in cache:
        return cache[source]
    material = {"name": Path(texture_archive_path(source)).stem if source else "untextured",
                "pbrMetallicRoughness": {"metallicFactor": 0.0, "roughnessFactor": 1.0}}
    texture = texture_for(source) if source and texture_for else None
    if texture is not None:
        builder.doc["images"].append({"uri": texture["uri"], "name": Path(texture["name"]).stem})
        builder.doc["textures"].append({"source": len(builder.doc["images"]) - 1, "sampler": 0})
        material["pbrMetallicRoughness"]["baseColorTexture"] = {"index": len(builder.doc["textures"]) - 1}
        material["extras"] = {"aoe3_texture": texture["name"], "aoe3_alpha": texture["alpha"]}
    elif source:
        material["extras"] = {"aoe3_texture_missing": source}
    builder.doc["materials"].append(material)
    cache[source] = len(builder.doc["materials"]) - 1
    return cache[source]


def write_gltf(model, clips, gltf_path, texture_for=None, include_meshes=True):
    gltf_path = Path(gltf_path)
    gltf_path.parent.mkdir(parents=True, exist_ok=True)
    builder = GltfBuilder("3rdAge importer (gr2.py)")
    doc = builder.doc
    bone_nodes = []
    for bone in model.bones:
        node = {"name": bone.name, "translation": bone.translation.tolist(), "rotation": bone.rotation.tolist()}
        if not np.allclose(bone.scale, 1.0):
            node["scale"] = bone.scale.tolist()
        doc["nodes"].append(node)
        bone_nodes.append(len(doc["nodes"]) - 1)
    roots = []
    for index, bone in enumerate(model.bones):
        if bone.parent < 0:
            roots.append(bone_nodes[index])
        else:
            doc["nodes"][bone_nodes[bone.parent]].setdefault("children", []).append(bone_nodes[index])
    inverse_binds = np.array([bone.inverse_bind for bone in model.bones])
    doc["skins"].append({"name": model.name, "joints": bone_nodes, "skeleton": roots[0],
                         "inverseBindMatrices": builder.accessor(inverse_binds, FLOAT, "MAT4")})
    materials = {}
    mesh_nodes = []
    for mesh in model.meshes if include_meshes else []:
        attributes = {"POSITION": builder.accessor(mesh.positions, FLOAT, "VEC3", ARRAY_BUFFER, bounds=True)}
        if mesh.normals is not None:
            lengths = np.linalg.norm(mesh.normals, axis=1, keepdims=True)
            attributes["NORMAL"] = builder.accessor(mesh.normals / np.where(lengths > 0, lengths, 1), FLOAT, "VEC3", ARRAY_BUFFER)
        if mesh.uvs is not None:
            attributes["TEXCOORD_0"] = builder.accessor(mesh.uvs, FLOAT, "VEC2", ARRAY_BUFFER)
        joint_type = UINT8 if len(model.bones) <= 256 else UINT16
        attributes["JOINTS_0"] = builder.accessor(mesh.joints, joint_type, "VEC4", ARRAY_BUFFER)
        attributes["WEIGHTS_0"] = builder.accessor(mesh.weights, FLOAT, "VEC4", ARRAY_BUFFER)
        primitives = []
        for primitive in mesh.primitives:
            index_type = UINT16 if len(mesh.positions) < 65536 else UINT32
            primitives.append({
                "attributes": attributes,
                "indices": builder.accessor(primitive.indices, index_type, "SCALAR", ELEMENT_ARRAY_BUFFER),
                "material": add_material(builder, primitive.material, texture_for, materials),
            })
        doc["meshes"].append({"name": mesh.name, "primitives": primitives})
        doc["nodes"].append({"name": mesh.name, "mesh": len(doc["meshes"]) - 1, "skin": 0})
        mesh_nodes.append(len(doc["nodes"]) - 1)
    doc["scenes"][0]["nodes"] = mesh_nodes + roots
    for clip in clips:
        animation = {"name": clip.name, "channels": [], "samplers": []}
        for bone, (times, translation, rotation, scale) in sorted(clip.channels.items()):
            time_accessor = builder.accessor(times, FLOAT, "SCALAR", bounds=True)
            outputs = [("translation", translation, "VEC3"), ("rotation", rotation, "VEC4")]
            if not np.allclose(scale, 1.0, atol=1e-4):
                outputs.append(("scale", scale, "VEC3"))
            for path, values, kind in outputs:
                animation["samplers"].append({"input": time_accessor, "output": builder.accessor(values, FLOAT, kind),
                                              "interpolation": "LINEAR"})
                animation["channels"].append({"sampler": len(animation["samplers"]) - 1,
                                              "target": {"node": bone_nodes[bone], "path": path}})
        doc["animations"].append(animation)
    doc["scenes"][0]["extras"] = {"aoe3_source": model.source, "units_per_meter_declared": model.units_per_meter,
                                  "basis_declared": model.basis, "rig": rig_id(model)}
    builder.save(gltf_path)
    return gltf_path


def entry_for(archive_set, path):
    candidates = [path, "art/" + path]
    for candidate in candidates:
        for suffix in ("", ".gr2"):
            entry = archive_set.get(candidate.replace("\\", "/") + suffix)
            if entry is not None:
                return entry
    raise GrannyError(f"not in the archives: {path}")


def parse_anim_argument(text):
    if "=" not in text:
        raise GrannyError(f"--anim needs NAME=PATH[,PATH...], got {text!r}")
    name, paths = text.split("=", 1)
    return name, [p for p in paths.split(",") if p]


def cmd_info(root, args):
    with ArchiveSet(root) as archive_set:
        document = dump(root, entry_for(archive_set, args.path))
    info = document["file_info"]
    art = info.get("ArtToolInfo") or {}
    print(f"Granny {document['granny_version']}, from {info.get('FromFileName')!r}")
    print(f"art tool {art.get('FromArtToolName')!r}, units per meter {art.get('UnitsPerMeter')}, "
          f"right {art.get('RightVector')} up {art.get('UpVector')} back {art.get('BackVector')}")
    for key in ("Textures", "Materials", "Skeletons", "Meshes", "Models", "Animations"):
        print(f"{key}: {len(info.get(key) or [])}")
    for model_index, model in enumerate(info.get("Models") or []):
        parsed = read_model(document, model_index)
        print(f"model {model_index} {parsed.name!r}: {len(parsed.bones)} bones, meshes:")
        for mesh in parsed.meshes:
            triangles = sum(len(p.indices) for p in mesh.primitives) // 3
            print(f"  {mesh.name!r}: {len(mesh.positions)} vertices, {triangles} triangles, "
                  f"textures {[p.material for p in mesh.primitives]}, winding flipped {mesh.winding_flipped}")
    for animation in info.get("Animations") or []:
        print(f"animation {animation['Name']!r}: {animation['Duration']:.3f}s")
    return 0


def cmd_gltf(root, args):
    anims = [parse_anim_argument(text) for text in args.anim or []]
    with ArchiveSet(root) as archive_set:
        model_entry = entry_for(archive_set, args.model)
        model = read_model(dump(root, model_entry), args.model_index)
        clips = []
        for name, paths in anims:
            sample_list = [sample(root, model_entry, entry_for(archive_set, p), args.fps, args.model_index) for p in paths]
            for path, samples in zip(paths, sample_list):
                matched = sum(1 for t in samples["tracks"] if t in samples["bones"])
                print(f"  {name}: {path} -> {samples['duration']:.3f}s, {matched}/{len(samples['tracks'])} tracks on bones")
            clips.append(layered_clip(name, sample_list, model))
        if not is_safe(args.name):
            raise GrannyError(f"bad output name {args.name!r}")
        out_dir = Path(args.out) / args.name
        path = write_gltf(model, clips, out_dir / f"{args.name}.gltf", preview_textures(archive_set, out_dir))
    for mesh in model.meshes:
        print(f"  mesh {mesh.name!r}: {len(mesh.positions)} vertices, winding flipped: {mesh.winding_flipped}")
    print(f"wrote {path}")
    return 0


def build_parser():
    parser = argparse.ArgumentParser(prog="gr2.py")
    parser.add_argument("--install")
    sub = parser.add_subparsers(dest="command", required=True)
    info = sub.add_parser("info")
    info.add_argument("path")
    gltf = sub.add_parser("gltf")
    gltf.add_argument("--model", required=True)
    gltf.add_argument("--model-index", type=int, default=0)
    gltf.add_argument("--anim", action="append")
    gltf.add_argument("--name", required=True)
    gltf.add_argument("--out", default=str(DEFAULT_GLTF_DIR))
    gltf.add_argument("--fps", type=float, default=DEFAULT_FPS)
    return parser


COMMANDS = {"info": cmd_info, "gltf": cmd_gltf}


def main(argv=None):
    args = build_parser().parse_args(argv)
    sys.stdout.reconfigure(encoding="utf-8")
    root = find_install(args.install)
    if root is None:
        print("AoE3 install not found. Pass --install with the folder that contains age3.exe.", file=sys.stderr)
        return 1
    try:
        return COMMANDS[args.command](root, args)
    except (GrannyError, BarError, ddt.DdtError) as error:
        print(f"error: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
