import argparse
import hashlib
import itertools
import json
import struct
import subprocess
import sys
from dataclasses import dataclass, field
from pathlib import Path

import numpy as np

import ddt
import granny7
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


PACKED_MAGIC = bytes([0x01, 0xCD, 0xAB, 0xFD])
PACKED_HEADER = struct.Struct("<16I")
PACKED_RUN = struct.Struct("<HHI")
PACKED_BLOCK_WORDS = 28
PACKED_SKINNED_WORDS = 8


class GrannyError(Exception):
    pass


SHEAR_TOLERANCE = 1e-3
REFERENCE_UNITS = 0.615157485
DE_MARK = "$de"
BIPED_PREFIX = "bip01_"
BIPED_ROOT = "Bip01"
PELVIS_SUFFIX = "_pelvis"
DE_TEXTURE_SIZE = 512
BASE_COLOR_SUFFIX = "_basecolor.ddt"
DETAILS_SUFFIX = "_Details.ddt"
DE_MATERIAL_SUFFIX = ".material.xmb"
DE_PREFIXES = ("art/units/", "art/buildings/")
DE_HELD_PREFIX = "art/units/"
DE_TWO_SIDED_WORDS = ("doublesided", "speedtree")
DE_CUTOUT_WORDS = ("cutout", "speedtree")
RIG_SHIFT_LIMIT = 0.03
RIG_TURN_LIMIT = 3.0
RIG_SCALE_LIMIT = 0.03
RIG_MISSING_LIMIT = 2
UPRIGHT_TURNS = {
    "none": np.eye(3),
    "z_up": np.array([[1.0, 0.0, 0.0], [0.0, 0.0, 1.0], [0.0, -1.0, 0.0]]),
    "z_down": np.array([[1.0, 0.0, 0.0], [0.0, 0.0, -1.0], [0.0, 1.0, 0.0]]),
}
UPRIGHT_GAIN = 0.5
SIZE_RATIO_LIMIT = 1.6
CENTER_SHIFT_LIMIT = 0.25
ALIGN_SAMPLES = 400
ALIGN_AXIS_FLOOR = 0.1
ALIGN_KEEP = 0.8
ALIGN_STEPS = 8
ALIGN_SETTLE = 1e-4
ALIGN_CANDIDATES = 4
ALIGN_FIT_LIMIT = 0.02
ALIGN_TURN_GAIN = 0.9
ALIGN_MOVE_GAIN = 0.8
ALIGN_NOTE = "placed like legacy"
CUTOUT_HOLE_ALPHA = 128
CUTOUT_TEAM_ALPHA = 8
SANE_TRANSLATION = 500.0
IDENTITY_QUATERNION = (0.0, 0.0, 0.0, 1.0)
MIN_AXIS = 1e-8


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


def is_sheared(scale_shear):
    matrix = np.asarray(scale_shear, dtype=np.float64).reshape(3, 3)
    return float(np.abs(matrix - np.diag(np.diagonal(matrix))).max()) > SHEAR_TOLERANCE


def split_scale_shear(rotation, scale_shear):
    matrix = np.asarray(scale_shear, dtype=np.float64).reshape(3, 3)
    if not is_sheared(matrix):
        return np.asarray(rotation, dtype=np.float64), np.diagonal(matrix).copy()
    scale = np.linalg.norm(matrix, axis=0)
    scale = np.where(scale > MIN_AXIS, scale, MIN_AXIS)
    if np.linalg.det(matrix) < 0:
        scale[0] = -scale[0]
    left, _, right = np.linalg.svd(matrix / scale)
    turn = left @ right
    if np.linalg.det(turn) < 0:
        left[:, -1] = -left[:, -1]
        turn = left @ right
    return matrix_to_quaternion(quaternion_to_matrix(np.asarray(rotation, dtype=np.float64)) @ turn), scale


def compose(translation, rotation, scale):
    matrix = np.eye(4)
    matrix[:3, :3] = quaternion_to_matrix(np.asarray(rotation, dtype=np.float64)) @ np.diag(scale)
    matrix[:3, 3] = translation
    return matrix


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
    material_name: str = ""
    two_sided: bool = False
    opacity_map: bool = False
    cutout: bool = False


ALPHATEST_WORD = "alphatest"
ALPHA_NAMES = ("alpha",)
TEAM_WORDS = ("playercol", "pixelx", "xform")
MASK_ALPHA = 128
COLOURED_MASK = 0.3
MASKED_SHARE = 0.85
MASK_MIN_SAMPLES = 8
STRUCTURE_PREFIXES = ("art/units/naval/", "art/buildings/constructions/")
VEHICLE_PREFIXES = ("art/units/trade/", "art/units/trains/", "art/units/villagers/covered_wagon/",
                    "art/units/villagers/settler_wagon/", "art/units/cavalry/war_wagon/")
WHEEL_PREFIXES = VEHICLE_PREFIXES + ("art/units/artillery/",)
SEE_THROUGH_SHARE = 0.15
SEE_THROUGH_ALPHA = 6
MASK_OPAQUE = 230
HOLE_SHARE = 0.01
MAX_HOLE_SHARE = 0.95
GRADED_SHARE = 0.35
DARK_HOLES = 0.5
ANIMAL_WORDS = ("horse", "donkey", "ox", "cow")
PACKED_NORMAL_SCALE = {13: 127.0, 17: 32767.0}
SAMPLE_POINTS = ((1 / 3, 1 / 3, 1 / 3), (0.6, 0.2, 0.2), (0.2, 0.6, 0.2), (0.2, 0.2, 0.6))
DENSE_STEPS = 6
DENSE_POINTS = tuple((a / DENSE_STEPS, b / DENSE_STEPS, (DENSE_STEPS - a - b) / DENSE_STEPS)
                     for a in range(DENSE_STEPS + 1) for b in range(DENSE_STEPS + 1 - a))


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


def is_de_model(entry):
    return granny7.is_granny7(entry.archive.read(entry, 16))


def bone_key(name):
    return (name or "").replace("_", " ").lower()


def biped_alias(names):
    for name in names:
        if name and name.lower().endswith(PELVIS_SUFFIX):
            prefix = name[:-len(PELVIS_SUFFIX)]
            if prefix.lower() != BIPED_PREFIX.rstrip("_") and prefix in names:
                return prefix
    return None


def adopt_legacy_names(document, legacy_names=()):
    legacy = {bone_key(name): name for name in legacy_names}
    info = document.get("file_info") or {}
    alias = biped_alias({bone.get("Name") for skeleton in info.get("Skeletons") or [] for bone in skeleton.get("Bones") or []})

    def renamed(name):
        if not name:
            return name
        if alias and bone_key(name) not in legacy:
            if name == alias:
                name = BIPED_ROOT
            elif name.startswith(alias + "_"):
                name = BIPED_PREFIX + name[len(alias) + 1:]
        if bone_key(name) in legacy:
            return legacy[bone_key(name)]
        if name.lower().startswith(BIPED_PREFIX):
            return name.replace("_", " ")
        return name

    for skeleton in info.get("Skeletons") or []:
        for bone in skeleton.get("Bones") or []:
            bone["Name"] = renamed(bone.get("Name"))
    for mesh in info.get("Meshes") or []:
        for binding in mesh.get("BoneBindings") or []:
            binding["BoneName"] = renamed(binding.get("BoneName"))
    return document


def dump_de(entry, legacy_names=()):
    try:
        document = granny7.read_document(entry.read())
    except granny7.Granny7Error as error:
        raise GrannyError(f"{entry.path}: {error}") from None
    document[DE_MARK] = True
    return adopt_legacy_names(document, legacy_names)


def dump(root, entry):
    if is_de_model(entry):
        return dump_de(entry)
    source = stage(entry)
    target = source.with_suffix(".dump.json")
    run_helper(root, "dump", source, target)
    document = resolve(json.loads(target.read_text(encoding="utf-8")))
    meshes = ((document.get("file_info") or {}).get("Meshes")) or []
    for mesh in meshes:
        if mesh and _is_packed(mesh):
            mesh["$packed"] = True
    if any(not _has_positions(mesh) and not mesh.get("$packed") for mesh in meshes if mesh):
        converted_path = source.with_suffix(".vertices.json")
        run_helper(root, "vertices", source, converted_path)
        converted = json.loads(converted_path.read_text(encoding="utf-8")).get("meshes") or []
        for mesh, data in zip(meshes, converted):
            if mesh and data and not _has_positions(mesh) and not mesh.get("$packed"):
                mesh["$converted"] = data
    return document


def _is_packed(mesh):
    vertices = ((mesh.get("PrimaryVertexData") or {}).get("Vertices")) or {}
    rows = vertices.get("rows") or []
    layout = vertices.get("$layout") or []
    return len(layout) == 1 and len(rows) >= 4 and bytes(int(row[0]) & 0xFF for row in rows[:4]) == PACKED_MAGIC


def _has_positions(mesh):
    vertices = ((mesh.get("PrimaryVertexData") or {}).get("Vertices")) or {}
    return any(member[0] == "Position" for member in vertices.get("$layout") or [])


def packed_blob(mesh):
    return bytes(int(row[0]) & 0xFF for row in mesh["PrimaryVertexData"]["Vertices"]["rows"])


def unpack_directions(words):
    words = np.asarray(words, dtype=np.uint32)
    return np.stack([(words >> shift) & 0x7F for shift in (0, 8, 16)], axis=1).astype(np.float64) / 63.5 - 1.0


def unpack_vertices(blob):
    if len(blob) < PACKED_HEADER.size or blob[:4] != PACKED_MAGIC:
        raise GrannyError("packed vertex block does not start with 0xFDABCD01")
    header = PACKED_HEADER.unpack_from(blob)
    size, count = header[1], header[3]
    runs, run_bytes, blocks, block_bytes, skinned, skinned_bytes, rigid, _ = header[4:12]
    block_offset = PACKED_HEADER.size + run_bytes
    skinned_offset = block_offset + block_bytes
    if (size + 12 != len(blob) or skinned_offset + skinned_bytes != len(blob) or run_bytes < runs * PACKED_RUN.size
            or block_bytes != blocks * PACKED_BLOCK_WORDS * 4 or skinned_bytes != skinned * PACKED_SKINNED_WORDS * 4
            or rigid != blocks * 4 or rigid + skinned != count):
        raise GrannyError(f"packed vertex block has an unknown layout: header {list(header[:12])}, {len(blob)} bytes")
    block_words = np.frombuffer(blob, dtype="<u4", count=blocks * PACKED_BLOCK_WORDS, offset=block_offset)
    block_words = block_words.reshape(blocks, PACKED_BLOCK_WORDS)
    block_floats = block_words.view("<f4")
    rigid_bones = np.full(rigid, -1, dtype=np.int64)
    for index in range(runs):
        run_blocks, first, bone = PACKED_RUN.unpack_from(blob, PACKED_HEADER.size + index * PACKED_RUN.size)
        if first + run_blocks * 4 > rigid:
            raise GrannyError(f"packed vertex block: bone run {index} ends past the {rigid} rigid vertices")
        rigid_bones[first:first + run_blocks * 4] = bone
    if (rigid_bones < 0).any():
        raise GrannyError("packed vertex block: some rigid vertices belong to no bone run")
    skinned_words = np.frombuffer(blob, dtype="<u4", count=skinned * PACKED_SKINNED_WORDS, offset=skinned_offset)
    skinned_words = skinned_words.reshape(skinned, PACKED_SKINNED_WORDS)
    skinned_floats = skinned_words.view("<f4")
    positions = np.vstack([block_floats[:, 0:12].reshape(blocks, 3, 4).transpose(0, 2, 1).reshape(rigid, 3),
                           skinned_floats[:, 0:3]]).astype(np.float64)
    normals = unpack_directions(np.concatenate([block_words[:, 12:16].reshape(rigid), skinned_words[:, 4]]))
    uvs = np.vstack([block_floats[:, 20:28].reshape(rigid, 2), skinned_floats[:, 6:8]]).astype(np.float64)
    influences = skinned_words[:, 3].astype(np.int64)
    weights = np.zeros((count, 4))
    bones = np.zeros((count, 4))
    weights[:rigid, 0] = 255.0
    bones[:rigid, 0] = rigid_bones
    weights[rigid:, 0] = influences & 0xFF
    weights[rigid:, 1] = (influences >> 8) & 0xFF
    bones[rigid:, 0] = (influences >> 16) & 0xFF
    bones[rigid:, 1] = (influences >> 24) & 0xFF
    return positions, normals, uvs, weights, bones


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
    converted = conversion.scale_shear(scale_shear)[0]
    turned, scale = split_scale_shear(conversion.quaternions(rotation)[0], converted)
    return conversion.points(translation), turned, scale, is_sheared(converted)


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


def material_flags(material):
    if not material:
        return "", False, False
    extended = (material.get("ExtendedData") or {}).get("value") or {}
    try:
        two_sided = int(extended.get("Two-sided") or 0) == 1
    except (TypeError, ValueError):
        two_sided = False
    opacity = any("opacity" in (slot.get("Usage") or "").lower() for slot in material.get("Maps") or [])
    return material.get("Name") or "", two_sided, opacity


_alpha_images = {}


def covered_texels(mesh, primitive, png_path, points=SAMPLE_POINTS):
    if mesh.uvs is None or not png_path:
        return None
    if png_path not in _alpha_images:
        try:
            from PIL import Image
            _alpha_images[png_path] = np.array(Image.open(png_path).convert("RGBA"))
        except OSError:
            _alpha_images[png_path] = None
    texels = _alpha_images[png_path]
    if texels is None:
        return None
    height, width = texels.shape[:2]
    triangles = primitive.indices.reshape(-1, 3)
    if not len(triangles):
        return None
    values = []
    for weights in points:
        uv = mesh.uvs[triangles[:, 0]] * weights[0] + mesh.uvs[triangles[:, 1]] * weights[1] + mesh.uvs[triangles[:, 2]] * weights[2]
        uv = uv[np.isfinite(uv).all(axis=1)]
        if not len(uv):
            continue
        x = np.clip((uv[:, 0] % 1.0) * width, 0, width - 1).astype(int)
        y = np.clip((uv[:, 1] % 1.0) * height, 0, height - 1).astype(int)
        values.append(texels[y, x])
    return np.concatenate(values) if values else None


def covered_alpha(mesh, primitive, png_path, points=SAMPLE_POINTS):
    texels = covered_texels(mesh, primitive, png_path, points)
    return None if texels is None else texels[:, 3]


def see_through_share(mesh, primitive, png_path):
    values = covered_alpha(mesh, primitive, png_path)
    return 0.0 if values is None else float(np.mean(values < SEE_THROUGH_ALPHA))


def hole_mask(mesh, primitive, png_path):
    texels = covered_texels(mesh, primitive, png_path, DENSE_POINTS)
    if texels is None or not len(texels):
        return False
    alpha = texels[:, 3]
    empty = alpha < SEE_THROUGH_ALPHA
    holes = float(np.mean(empty))
    graded = float(np.mean(~empty & (alpha < MASK_OPAQUE)))
    if not HOLE_SHARE < holes < MAX_HOLE_SHARE or graded >= GRADED_SHARE:
        return False
    return float(texels[empty][:, :3].mean()) / 255.0 < DARK_HOLES


def coloured_under_mask(mesh, primitive, png_path):
    texels = covered_texels(mesh, primitive, png_path)
    if texels is None:
        return False
    under = texels[texels[:, 3] < MASK_ALPHA][:, :3].astype(np.float32) / 255.0
    if len(under) < MASK_MIN_SAMPLES or len(under) < len(texels) * MASKED_SHARE:
        return False
    brightest = under.max(axis=1)
    saturation = (brightest - under.min(axis=1)) / np.maximum(brightest, 1e-6)
    return float(np.mean(saturation)) >= COLOURED_MASK


def false_mask(mesh, primitive, texture):
    if texture is not None and texture.get("de"):
        return False
    if mesh is None or texture is None or texture.get("alpha") != "player_color" or team_material(primitive.material_name):
        return False
    return coloured_under_mask(mesh, primitive, texture.get("png_path"))


def material_word(name):
    return "".join(character for character in name.lower() if character.isalnum())


def team_material(name):
    word = material_word(name)
    return any(team in word for team in TEAM_WORDS)


def vehicle_model(source):
    return source.startswith(VEHICLE_PREFIXES) and not any(word in source.rsplit("/", 1)[-1] for word in ANIMAL_WORDS)


def wants_alpha_test(source_path, mesh, primitive, texture):
    name = primitive.material_name.lower()
    if texture is None:
        return False
    if texture.get("de"):
        return primitive.cutout
    if not team_material(name) and (ALPHATEST_WORD in name or name.strip() in ALPHA_NAMES):
        return True
    if primitive.two_sided and primitive.opacity_map and not team_material(name):
        return True
    source = (source_path or "").replace("\\", "/").lower()
    if texture.get("alpha") != "player_color":
        return False
    if vehicle_model(source):
        return hole_mask(mesh, primitive, texture.get("png_path"))
    if team_material(name):
        return False
    if source.startswith(STRUCTURE_PREFIXES):
        return see_through_share(mesh, primitive, texture.get("png_path")) > SEE_THROUGH_SHARE
    return False


def read_mesh(mesh, bone_lookup, conversion):
    vertices = (mesh.get("PrimaryVertexData") or {}).get("Vertices") or {}
    layout, rows = vertices.get("$layout") or [], vertices.get("rows") or []
    positions = None if mesh.get("$packed") or not layout else column(layout, rows, "Position")[0]
    converted_indices = None
    if mesh.get("$packed"):
        positions, normals, uvs, weights, palette_indices = unpack_vertices(packed_blob(mesh))
        weight_type = 12
    elif (positions is None or len(positions) == 0) and mesh.get("$converted"):
        table = np.array(mesh["$converted"]["rows"], dtype=np.float64).reshape(-1, 16)
        positions = table[:, 0:3]
        weights, weight_type = table[:, 3:7], 12
        palette_indices = table[:, 7:11]
        normals = table[:, 11:14]
        uvs = table[:, 14:16]
        converted_indices = mesh["$converted"].get("indices") or []
    elif positions is None or len(positions) == 0:
        return None
    else:
        if not len(rows):
            return None
        normals, normal_type = column(layout, rows, "Normal")
        if normals is not None and normals.ndim == 2 and normals.shape[1] > 3:
            normals = normals[:, :3]
        if normals is not None and normal_type in PACKED_NORMAL_SCALE:
            normals = normals / PACKED_NORMAL_SCALE[normal_type]
        uvs, _ = column(layout, rows, "TextureCoordinates0")
        weights, weight_type = column(layout, rows, "BoneWeights")
        palette_indices, _ = column(layout, rows, "BoneIndices")
    bindings = [binding["BoneName"] for binding in mesh.get("BoneBindings") or []]
    missing = [name for name in bindings if name not in bone_lookup]
    if missing and any(name != mesh.get("Name") for name in missing):
        raise GrannyError(f"mesh {mesh['Name']!r} binds bones the skeleton lacks: {missing}")
    palette = np.array([bone_lookup.get(name, 0) for name in bindings] or [0])
    if palette_indices is not None and len(palette_indices) and palette_indices.max() >= len(palette):
        raise GrannyError(f"mesh {mesh['Name']!r} uses bone binding {int(palette_indices.max())} of {len(palette)}")
    count = len(positions)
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
    if converted_indices is not None and (len(flat) == 0 or flat.max(initial=0) >= len(positions)):
        flat = np.array(converted_indices, dtype=np.int64)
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
        primitives.append(Primitive(diffuse_texture(material), part.reshape(-1), *material_flags(material)))
    return Mesh(mesh["Name"], positions, normals, uvs, joints, weights, primitives, flipped)


def read_model(document, model_index=0):
    info = document["file_info"]
    models = info.get("Models") or []
    if model_index >= len(models):
        raise GrannyError(f"file has {len(models)} models, index {model_index} requested")
    model = models[model_index]
    skeleton = model["Skeleton"]
    art = info.get("ArtToolInfo") or {}
    conversion = Conversion.from_art_tool(art, None if document.get(DE_MARK) else REFERENCE_UNITS)
    bones = []
    sheared = []
    for bone in skeleton["Bones"]:
        translation, rotation, scale, slanted = rest_transform(bone["Transform"], conversion)
        inverse = conversion.inverse_bind(bone["InverseWorldTransform"])
        bones.append(Bone(bone["Name"], bone["ParentIndex"], translation, rotation, scale, inverse))
        sheared.append(slanted)
    if document.get(DE_MARK):
        fold_placement(bones, model.get("InitialPlacement"), conversion)
    rebind_sheared(bones, sheared)
    lookup = {bone.name: index for index, bone in enumerate(bones)}
    meshes = [mesh for mesh in (read_mesh(binding["Mesh"], lookup, conversion) for binding in model.get("MeshBindings") or []
              if ((binding["Mesh"].get("PrimaryVertexData") or {}).get("Vertices") or {}).get("rows") or binding["Mesh"].get("$converted")) if mesh is not None]
    if model.get("MeshBindings") and not meshes:
        raise GrannyError(f"{model.get('Name')}: no mesh with a readable vertex format")
    basis = {key: art.get(key) for key in ("RightVector", "UpVector", "BackVector", "Origin")}
    return Model(model["Name"], info.get("FromFileName") or "", bones, meshes, art.get("UnitsPerMeter"), basis)


def decompose(matrix):
    scale = np.linalg.norm(matrix[:3, :3], axis=0)
    turn = matrix[:3, :3] / np.where(scale > MIN_AXIS, scale, 1.0)
    if np.linalg.det(turn) < 0:
        scale[0] = -scale[0]
        turn[:, 0] = -turn[:, 0]
    return matrix[:3, 3].copy(), matrix_to_quaternion(turn), scale


def fold_placement(bones, placement, conversion):
    if not placement or not placement.get("flags"):
        return
    translation, rotation, scale, _ = rest_transform(placement, conversion)
    frame = compose(translation, rotation, scale)
    for bone in bones:
        if bone.parent < 0:
            bone.translation, bone.rotation, bone.scale = decompose(frame @ compose(bone.translation, bone.rotation, bone.scale))


def turn_model(model, turn):
    frame = np.eye(4)
    frame[:3, :3] = turn
    undo = np.linalg.inv(frame)
    for mesh in model.meshes:
        mesh.positions = mesh.positions @ turn.T
        if mesh.normals is not None:
            mesh.normals = mesh.normals @ turn.T
    for bone in model.bones:
        inverse = np.asarray(bone.inverse_bind, dtype=np.float64).reshape(4, 4).T @ undo
        bone.inverse_bind = inverse.T.reshape(16)
        if bone.parent < 0:
            bone.translation, bone.rotation, bone.scale = decompose(frame @ compose(bone.translation, bone.rotation, bone.scale))


def model_bounds(model):
    points = [mesh.positions for mesh in model.meshes if mesh.positions is not None and len(mesh.positions)]
    if not points:
        return None
    stacked = np.vstack(points)
    return stacked.min(axis=0), stacked.max(axis=0)


def upright_turn(legacy, de):
    target, own = model_bounds(legacy), model_bounds(de)
    if target is None or own is None:
        return "none"
    size = float(np.max(target[1] - target[0])) or 1.0

    def miss(turn):
        corners = np.array([[x, y, z] for x in (own[0][0], own[1][0]) for y in (own[0][1], own[1][1]) for z in (own[0][2], own[1][2])]) @ turn.T
        return (np.abs(corners.min(axis=0) - target[0]).sum() + np.abs(corners.max(axis=0) - target[1]).sum()) / size

    misses = {name: miss(turn) for name, turn in UPRIGHT_TURNS.items()}
    best = min(misses, key=misses.get)
    return best if best != "none" and misses[best] < misses["none"] * UPRIGHT_GAIN else "none"


def rebind_sheared(bones, sheared):
    affected = list(sheared)
    changed = True
    while changed:
        changed = False
        for index, bone in enumerate(bones):
            if not affected[index] and 0 <= bone.parent < len(bones) and affected[bone.parent]:
                affected[index] = True
                changed = True
    if not any(affected):
        return
    world = {}

    def world_of(index):
        if index not in world:
            bone = bones[index]
            local = compose(bone.translation, bone.rotation, bone.scale)
            world[index] = world_of(bone.parent) @ local if 0 <= bone.parent < len(bones) and bone.parent != index else local
        return world[index]

    for index, bone in enumerate(bones):
        if not affected[index]:
            continue
        try:
            inverse = np.linalg.inv(world_of(index))
        except np.linalg.LinAlgError:
            continue
        bone.inverse_bind = inverse.T.reshape(16)


IMAGE_SUFFIXES = (".tga", ".bmp", ".dds", ".png", ".jpg")
LOW_DETAIL_PREFIX = "lp_"


def texture_archive_path(source):
    text = source.replace("\\", "/")
    if text.lower().startswith("art/"):
        return text
    for word in ("/art/", "/production/"):
        marker = text.lower().find(word)
        if marker >= 0:
            return "art/" + text[marker + len(word):]
    return "art/" + text.rsplit("/", 1)[-1]


def find_texture(archive_set, source):
    path = texture_archive_path(source)
    folder, _, name = path.rpartition("/")
    bare = name.rsplit(".", 1)[0] if name.lower().endswith(IMAGE_SUFFIXES) else name
    entry = archive_set.get(path)
    if entry is None and bare != name:
        entry = archive_set.get(f"{folder}/{bare}.ddt")
    if entry is None:
        matches = archive_set.glob("*/" + name.lower())
        if not matches and bare != name:
            matches = archive_set.glob("*/" + bare.lower() + ".ddt")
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


def insane_frames(values):
    values = np.array(values, dtype=np.float64)
    finite = np.all(np.isfinite(values), axis=1)
    magnitude = np.where(finite[:, None], np.abs(np.nan_to_num(values)), np.inf).max(axis=1)
    return magnitude > SANE_TRANSLATION


def hold_sane(values):
    values = np.array(values, dtype=np.float64)
    bad = insane_frames(values)
    last = None
    for frame in range(len(values)):
        if not bad[frame]:
            last = values[frame].copy()
        else:
            values[frame] = last if last is not None else 0.0
    return values


def clip_from_samples(name, samples, model, retime_to=None):
    bone_index = {bone.name: index for index, bone in enumerate(model.bones)}
    sample_bones = samples["bones"]
    frames = np.array(samples["frames"], dtype=np.float64)
    times = np.array(samples["times"], dtype=np.float64)
    if retime_to and samples["duration"] > 0:
        times = times * (retime_to / samples["duration"])
    conversion = Conversion.from_art_tool(samples.get("anim_art_tool"), REFERENCE_UNITS)
    channels = {}
    for track in samples["tracks"]:
        if track not in bone_index or track not in sample_bones:
            continue
        column_index = sample_bones.index(track)
        data = frames[:, column_index, :]
        points = conversion.points(data[:, 0:3])
        lost = insane_frames(points)
        translation = hold_sane(points)
        turned = conversion.quaternions(data[:, 3:7])
        matrices = conversion.scale_shear(data[:, 7:16])
        scale = np.diagonal(matrices, axis1=1, axis2=2).copy()
        for frame in range(len(matrices)):
            if is_sheared(matrices[frame]):
                turned[frame], scale[frame] = split_scale_shear(turned[frame], matrices[frame])
        scale[lost] = 0.0
        for frame in np.flatnonzero(lost):
            if frame > 0:
                turned[frame] = turned[frame - 1]
        turned[~np.all(np.isfinite(turned), axis=1)] = IDENTITY_QUATERNION
        scale[~np.all(np.isfinite(scale), axis=1)] = 0.0
        rotation = continuous_quaternions(turned)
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


def de_level(info, size):
    level = 0
    while level + 1 < info.mip_count and max(info.level_size(level)) > size:
        level += 1
    return level


def details_entry(archive_set, entry):
    if not entry.path.lower().endswith(BASE_COLOR_SUFFIX):
        return None
    return archive_set.get(entry.path[:-len(BASE_COLOR_SUFFIX)] + DETAILS_SUFFIX)


def bake_de_texture(archive_set, entry, size=DE_TEXTURE_SIZE, cutout=False):
    from PIL import Image
    data = entry.read()
    _, image = ddt.decode(data, de_level(ddt.parse(data), size))
    image = image.convert("RGBA")
    pixels = np.array(image)
    holes = pixels[:, :, 3] < CUTOUT_HOLE_ALPHA if cutout else np.zeros(pixels.shape[:2], dtype=bool)
    details = details_entry(archive_set, entry)
    if details is not None:
        details_data = details.read()
        _, mask = ddt.decode(details_data, de_level(ddt.parse(details_data), size))
        red = mask.convert("RGB").getchannel("R")
        if red.size != image.size:
            red = red.resize(image.size, Image.BILINEAR)
        alpha = 255 - np.array(red, dtype=np.uint8)
        if holes.any():
            alpha = np.where(holes, 0, np.maximum(alpha, CUTOUT_TEAM_ALPHA)).astype(np.uint8)
        pixels[:, :, 3] = alpha
        return Image.fromarray(pixels, "RGBA"), "player_color"
    if holes.any():
        pixels[:, :, 3] = np.where(holes, 0, 255).astype(np.uint8)
        return Image.fromarray(pixels, "RGBA"), "transparency"
    return Image.fromarray(pixels[:, :, :3], "RGB"), "none"


def de_material_path(model_path):
    stem = model_path[:-4] if model_path.lower().endswith(".gr2") else model_path
    return stem + DE_MATERIAL_SUFFIX


def de_materials(archive_set, model_path):
    import xmb
    entry = archive_set.get(de_material_path(model_path))
    if entry is None:
        return {}
    document = xmb.decode(entry.read())
    root = document.root if hasattr(document, "root") else document
    materials = {}
    for submaterial in root.findall("submaterial"):
        definition = submaterial.find("materialdef")
        textures = {}
        for texture in submaterial.iter("texture"):
            override = texture.get("override")
            if texture.get("name") and override:
                textures[texture.get("name").lower()] = "art/" + override.replace("\\", "/") + ".ddt"
        materials[(submaterial.get("name") or "").lower()] = {
            "definition": (definition.get("name") if definition is not None else "") or "",
            "textures": textures,
        }
    return materials


def apply_de_materials(model, materials):
    matched = 0
    only = next(iter(materials.values())) if len(materials) == 1 else None
    cutouts = set()
    for mesh in model.meshes:
        for primitive in mesh.primitives:
            entry = materials.get(primitive.material_name.lower()) or only
            if entry is None:
                continue
            base = entry["textures"].get("basecolor")
            if base:
                primitive.material = base
                matched += 1
            kind = entry["definition"].lower()
            primitive.two_sided = any(word in kind for word in DE_TWO_SIDED_WORDS)
            primitive.cutout = any(word in kind for word in DE_CUTOUT_WORDS)
            if primitive.cutout and primitive.material:
                cutouts.add(primitive.material)
    return matched, cutouts


def bind_world(bone):
    return np.linalg.inv(np.asarray(bone.inverse_bind, dtype=np.float64).reshape(4, 4).T)


def turn_between(a, b):
    def rotation(matrix):
        u, _, vt = np.linalg.svd(matrix[:3, :3])
        return u @ vt
    relative = rotation(a).T @ rotation(b)
    return float(np.degrees(np.arccos(np.clip((np.trace(relative) - 1.0) / 2.0, -1.0, 1.0))))


def skin_bones(model):
    bound = set()
    for mesh in model.meshes:
        bound.update(int(joint) for joint in np.unique(mesh.joints[mesh.weights > 0]))
    return bound


def anchor_bones(legacy, de):
    legacy_roots = {bone_key(bone.name): index for index, bone in enumerate(legacy.bones) if bone.parent < 0}
    for index, bone in enumerate(de.bones):
        if bone.parent < 0 and bone_key(bone.name) in legacy_roots:
            return legacy_roots[bone_key(bone.name)], index
    return None, None


def rest_worlds(model):
    worlds = [None] * len(model.bones)

    def world(index):
        if worlds[index] is None:
            bone = model.bones[index]
            local = compose(bone.translation, bone.rotation, bone.scale)
            worlds[index] = local if bone.parent < 0 else world(bone.parent) @ local
        return worlds[index]

    for index in range(len(model.bones)):
        world(index)
    return worlds


def posed_meshes(model):
    worlds = rest_worlds(model)
    skins = np.array([worlds[index] @ np.asarray(bone.inverse_bind, dtype=np.float64).reshape(4, 4).T
                      for index, bone in enumerate(model.bones)]) if model.bones else np.zeros((0, 4, 4))
    posed = []
    for mesh in model.meshes:
        if mesh.positions is None or not len(mesh.positions):
            continue
        positions = np.asarray(mesh.positions, dtype=np.float64)
        if mesh.joints is None or mesh.weights is None or not len(skins):
            posed.append((mesh, positions))
            continue
        joints = np.clip(np.asarray(mesh.joints, dtype=np.int64), 0, len(skins) - 1)
        weights = np.asarray(mesh.weights, dtype=np.float64)
        blended = np.einsum("vk,vkij->vij", weights, skins[joints])
        posed.append((mesh, np.einsum("vij,vj->vi", blended[:, :3, :3], positions) + blended[:, :3, 3]))
    return posed


def posed_points(model):
    points = [points for _, points in posed_meshes(model)]
    return np.vstack(points) if points else None


def in_frame(points, frame):
    inverse = np.linalg.inv(frame)
    return points @ inverse[:3, :3].T + inverse[:3, 3]


def local_bounds(model, bone_index, points=None):
    points = posed_points(model) if points is None else points
    if points is None:
        return None
    if bone_index is not None:
        points = in_frame(points, rest_worlds(model)[bone_index])
    return points.min(axis=0), points.max(axis=0)


def footprint_gap(target, own):
    if target is None or own is None:
        return None
    size_a, size_b = target[1] - target[0], own[1] - own[0]
    reach = float(max(size_a.max(), size_b.max(), MIN_AXIS))
    floor = reach * 0.1
    ratio = float(np.max(np.maximum(size_a + floor, size_b + floor) / np.minimum(size_a + floor, size_b + floor)))
    if ratio > SIZE_RATIO_LIMIT:
        return f"size changed: {ratio:.2f} times"
    shift = float(np.abs((target[0] + target[1]) / 2 - (own[0] + own[1]) / 2).max()) / reach
    if shift > CENTER_SHIFT_LIMIT:
        return f"moved: by {shift:.2f} of its size"
    return None


def same_footprint(legacy, de):
    legacy_points, de_points = posed_points(legacy), posed_points(de)
    in_model = footprint_gap(local_bounds(legacy, None, legacy_points), local_bounds(de, None, de_points))
    if in_model is None:
        return True, ""
    legacy_anchor, de_anchor = anchor_bones(legacy, de)
    if legacy_anchor is not None and footprint_gap(local_bounds(legacy, legacy_anchor, legacy_points),
                                                   local_bounds(de, de_anchor, de_points)) is None:
        return True, ""
    return False, in_model


def cube_turns():
    turns = []
    for order in itertools.permutations(range(3)):
        for signs in itertools.product((1.0, -1.0), repeat=3):
            turn = np.zeros((3, 3))
            for row, (column, sign) in enumerate(zip(order, signs)):
                turn[row, column] = sign
            if np.linalg.det(turn) > 0:
                turns.append(turn)
    return sorted(turns, key=lambda turn: -np.trace(turn))


CUBE_TURNS = cube_turns()


def surface_samples(model, count, seed):
    corners = [points[np.asarray(primitive.indices, dtype=np.int64).reshape(-1, 3)]
               for mesh, points in posed_meshes(model) for primitive in mesh.primitives if len(primitive.indices)]
    if not corners:
        return None
    corners = np.concatenate(corners)
    areas = np.linalg.norm(np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0]), axis=1)
    if areas.sum() <= 0:
        return corners.reshape(-1, 3)
    generator = np.random.default_rng(seed)
    picked = corners[generator.choice(len(corners), size=count, p=areas / areas.sum())]
    u, v = generator.random(count), generator.random(count)
    outside = u + v > 1
    u[outside], v[outside] = 1 - u[outside], 1 - v[outside]
    return picked[:, 0] + u[:, None] * (picked[:, 1] - picked[:, 0]) + v[:, None] * (picked[:, 2] - picked[:, 0])


def nearest_gaps(points, targets):
    distances = (points * points).sum(axis=1)[:, None] + (targets * targets).sum(axis=1)[None, :] - 2.0 * points @ targets.T
    closest = distances.argmin(axis=1)
    return targets[closest], np.sqrt(np.maximum(distances[np.arange(len(points)), closest], 0.0))


def shape_gap(target, own):
    return float(nearest_gaps(target, own)[1].mean() + nearest_gaps(own, target)[1].mean()) / 2


def fit_shift(target, own):
    shift = np.zeros(3)
    for _ in range(ALIGN_STEPS):
        moved = own + shift
        own_match, own_gap = nearest_gaps(moved, target)
        target_match, target_gap = nearest_gaps(target, moved)
        own_kept = own_gap <= np.quantile(own_gap, ALIGN_KEEP)
        target_kept = target_gap <= np.quantile(target_gap, ALIGN_KEEP)
        step = np.concatenate([(own_match - moved)[own_kept], (target - target_match)[target_kept]]).mean(axis=0)
        shift += step
        if np.abs(step).max() < ALIGN_SETTLE:
            break
    return shift


def turn_label(turn):
    angle = int(round(np.degrees(np.arccos(np.clip((np.trace(turn) - 1) / 2, -1.0, 1.0)))))
    if angle == 0:
        return "none"
    axis = np.array([turn[2, 1] - turn[1, 2], turn[0, 2] - turn[2, 0], turn[1, 0] - turn[0, 1]])
    if np.abs(axis).max() < MIN_AXIS:
        axis = (turn + np.eye(3))[:, int(np.argmax(np.linalg.norm(turn + np.eye(3), axis=0)))]
    return f"{angle} degrees about {'xyz'[int(np.argmax(np.abs(axis)))]}"


def align_attachment(legacy, de):
    target, own = surface_samples(legacy, ALIGN_SAMPLES, 0), surface_samples(de, ALIGN_SAMPLES, 1)
    if target is None or own is None:
        return None, ""
    legacy_anchor, de_anchor = anchor_bones(legacy, de)
    grip = rest_worlds(de)[de_anchor] if de_anchor is not None else np.eye(4)
    if legacy_anchor is not None:
        target = in_frame(target, rest_worlds(legacy)[legacy_anchor])
    own = in_frame(own, grip)
    reach = float(max(np.ptp(target, axis=0).max(), np.ptp(own, axis=0).max(), MIN_AXIS))
    scale = np.maximum(np.ptp(target, axis=0), ALIGN_AXIS_FLOOR * reach)
    scaled = target / scale

    def centred(turned):
        return turned + (scaled.mean(axis=0) - turned.mean(axis=0))

    screened = sorted(range(1, len(CUBE_TURNS)), key=lambda index: shape_gap(scaled, centred(own @ CUBE_TURNS[index].T / scale)))
    fitted = []
    for index in [0] + screened[:ALIGN_CANDIDATES]:
        turned = own @ CUBE_TURNS[index].T / scale
        shift = fit_shift(scaled, turned)
        fitted.append((shape_gap(scaled, turned + shift), index))
    best = min(fitted[1:], key=lambda item: item[0])
    index = best[1] if best[0] <= ALIGN_TURN_GAIN * fitted[0][0] else 0
    turned = own @ CUBE_TURNS[index].T / reach
    shift = fit_shift(target / reach, turned)
    before = shape_gap(target / reach, own / reach)
    gap = shape_gap(target / reach, turned + shift)
    shift = shift * reach
    if gap > ALIGN_FIT_LIMIT or gap > ALIGN_MOVE_GAIN * before:
        return None, f"place kept (gap {before:.3f}, fitted {gap:.3f})"
    move = np.eye(4)
    move[:3, :3] = CUBE_TURNS[index]
    move[:3, 3] = shift
    offset = ", ".join(f"{value:.3f}" for value in shift)
    return grip @ move @ np.linalg.inv(grip), f"{ALIGN_NOTE}: turned {turn_label(CUBE_TURNS[index])}, moved ({offset}), gap {before:.3f} to {gap:.3f}"


def move_mesh(model, move):
    undo = np.linalg.inv(move)
    worlds = rest_worlds(model)
    for index, bone in enumerate(model.bones):
        inverse = np.asarray(bone.inverse_bind, dtype=np.float64).reshape(4, 4).T
        world = worlds[index]
        bone.inverse_bind = (np.linalg.inv(world) @ move @ world @ inverse @ undo).T.reshape(16)
    for mesh in model.meshes:
        if mesh.positions is not None and len(mesh.positions):
            mesh.positions = np.asarray(mesh.positions, dtype=np.float64) @ move[:3, :3].T + move[:3, 3]
        if mesh.normals is not None and len(mesh.normals):
            mesh.normals = np.asarray(mesh.normals, dtype=np.float64) @ move[:3, :3].T


def de_rig_fits(legacy, de, animated_names=None):
    fits, reason = same_footprint(legacy, de)
    if not fits:
        return False, reason
    animated = {bone_key(name) for name in animated_names} if animated_names is not None else None
    legacy_bones = {bone_key(bone.name): bone for bone in legacy.bones}
    de_bones = {bone_key(bone.name): bone for bone in de.bones}
    driven = {bone_key(legacy.bones[index].name) for index in skin_bones(legacy)}
    if animated is not None:
        driven &= animated
    missing = sorted(key for key in driven if key not in de_bones)
    if driven and len(missing) > max(RIG_MISSING_LIMIT, len(driven) // 10):
        return False, f"DE lacks animated bones: {len(missing)} of {len(driven)} ({', '.join(missing[:3])}...)"
    shift = turn = stretch = 0.0
    compared = 0
    for index in skin_bones(de):
        key = bone_key(de.bones[index].name)
        if key not in legacy_bones or (animated is not None and key not in animated):
            continue
        a, b = bind_world(legacy_bones[key]), bind_world(de.bones[index])
        shift = max(shift, float(np.abs(a[:3, 3] - b[:3, 3]).max()))
        turn = max(turn, turn_between(a, b))
        stretch = max(stretch, float(np.abs(np.linalg.norm(a[:3, :3], axis=0) - np.linalg.norm(b[:3, :3], axis=0)).max()))
        compared += 1
    if shift > RIG_SHIFT_LIMIT:
        return False, f"bind pose moved: up to {shift:.3f}"
    if turn > RIG_TURN_LIMIT:
        return False, f"bind pose turned: up to {turn:.1f} degrees"
    if stretch > RIG_SCALE_LIMIT:
        return False, f"bind pose scaled: by up to {stretch:.2f}"
    return True, f"{compared} animated bones match (shift {shift:.3f}, turn {turn:.1f})"


def add_material(builder, primitive, texture_for, cache, mesh=None, source_path=None, textures=None):
    source = primitive.material
    textures = {} if textures is None else textures
    if source and texture_for and source not in textures:
        textures[source] = texture_for(source)
    texture = textures.get(source) if source else None
    alpha_test = bool(mesh is not None and wants_alpha_test(source_path, mesh, primitive, texture))
    team = team_material(primitive.material_name)
    unmasked = false_mask(mesh, primitive, texture)
    two_sided = bool(texture is not None and texture.get("de") and primitive.two_sided)
    key = (source, alpha_test, team, unmasked, two_sided)
    if key in cache:
        return cache[key]
    material = {"name": Path(texture_archive_path(source)).stem if source else "untextured",
                "pbrMetallicRoughness": {"metallicFactor": 0.0, "roughnessFactor": 1.0}}
    if texture is not None:
        builder.doc["images"].append({"uri": texture["uri"], "name": Path(texture["name"]).stem})
        builder.doc["textures"].append({"source": len(builder.doc["images"]) - 1, "sampler": 0})
        material["pbrMetallicRoughness"]["baseColorTexture"] = {"index": len(builder.doc["textures"]) - 1}
        material["extras"] = {"aoe3_texture": texture["name"], "aoe3_alpha": texture["alpha"],
                              "aoe3_material": primitive.material_name, "aoe3_alphatest": alpha_test, "aoe3_team": team,
                              "aoe3_unmasked": unmasked}
        if texture.get("de"):
            material["extras"]["aoe3_de"] = True
            material["extras"]["aoe3_two_sided"] = two_sided
        if two_sided:
            material["doubleSided"] = True
    elif source:
        material["extras"] = {"aoe3_texture_missing": source}
    builder.doc["materials"].append(material)
    cache[key] = len(builder.doc["materials"]) - 1
    return cache[key]


def write_gltf(model, clips, gltf_path, texture_for=None, include_meshes=True, source_path=None):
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
    textures = {}
    mesh_nodes = []
    full_names = {mesh.name.lower() for mesh in model.meshes}
    for mesh in model.meshes if include_meshes else []:
        if mesh.name.lower().startswith(LOW_DETAIL_PREFIX) and mesh.name.lower()[len(LOW_DETAIL_PREFIX):] in full_names:
            continue
        if mesh.positions is None or len(mesh.positions) == 0 or not any(len(primitive.indices) for primitive in mesh.primitives):
            continue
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
                "material": add_material(builder, primitive, texture_for, materials, mesh, source_path or model.source, textures),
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
