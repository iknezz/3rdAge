#include <windows.h>
#include <float.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct TypeDef {
    int Type;
    const char *Name;
    struct TypeDef *ReferenceType;
    int ArrayWidth;
    int Extra[3];
    unsigned int Ignored;
} TypeDef;

typedef struct Transform {
    unsigned int Flags;
    float Position[3];
    float Orientation[4];
    float ScaleShear[9];
} Transform;

enum {
    M_END = 0,
    M_INLINE = 1,
    M_REFERENCE = 2,
    M_REF_TO_ARRAY = 3,
    M_ARRAY_OF_REFS = 4,
    M_VARIANT = 5,
    M_UNSUPPORTED = 6,
    M_REF_TO_VARIANT_ARRAY = 7,
    M_STRING = 8,
    M_TRANSFORM = 9,
    M_REAL32 = 10,
    M_INT8 = 11,
    M_UINT8 = 12,
    M_BINORMAL_INT8 = 13,
    M_NORMAL_UINT8 = 14,
    M_INT16 = 15,
    M_UINT16 = 16,
    M_BINORMAL_INT16 = 17,
    M_NORMAL_UINT16 = 18,
    M_INT32 = 19,
    M_UINT32 = 20,
    M_REAL16 = 21,
    M_EMPTY_REF = 22
};

typedef const char *(__stdcall *GetVersionString_t)(void);
typedef void *(__stdcall *ReadEntireFileFromMemory_t)(int, void *);
typedef void *(__stdcall *GetFileInfo_t)(void *);
typedef void (__stdcall *FreeFile_t)(void *);
typedef int (__stdcall *GetMemberTypeSize_t)(const TypeDef *);
typedef int (__stdcall *GetTotalTypeSize_t)(const TypeDef *);
typedef void *(__stdcall *InstantiateModel_t)(const void *);
typedef void (__stdcall *FreeModelInstance_t)(void *);
typedef void *(__stdcall *BeginControlledAnimation_t)(float, const void *);
typedef void (__stdcall *SetTrackGroupTarget_t)(void *, int, void *);
typedef void *(__stdcall *EndControlledAnimation_t)(void *);
typedef void (__stdcall *SetModelClock_t)(void *, float);
typedef void *(__stdcall *NewLocalPose_t)(int);
typedef void (__stdcall *FreeLocalPose_t)(void *);
typedef void (__stdcall *SampleModelAnimations_t)(void *, int, int, void *);
typedef Transform *(__stdcall *GetLocalPoseTransform_t)(const void *, int);
typedef int (__stdcall *FindTrackGroupForModel_t)(const void *, const char *, int *);
typedef void (__stdcall *FreeControl_t)(void *);
typedef int (__stdcall *GetMeshVertexCount_t)(const void *);
typedef void (__stdcall *CopyMeshVertices_t)(const void *, const TypeDef *, void *);
typedef int (__stdcall *GetMeshIndexCount_t)(const void *);
typedef void (__stdcall *CopyMeshIndices_t)(const void *, int, void *);

static GetVersionString_t GrannyGetVersionString;
static ReadEntireFileFromMemory_t GrannyReadEntireFileFromMemory;
static GetFileInfo_t GrannyGetFileInfo;
static FreeFile_t GrannyFreeFile;
static GetMemberTypeSize_t GrannyGetMemberTypeSize;
static GetTotalTypeSize_t GrannyGetTotalTypeSize;
static InstantiateModel_t GrannyInstantiateModel;
static FreeModelInstance_t GrannyFreeModelInstance;
static BeginControlledAnimation_t GrannyBeginControlledAnimation;
static SetTrackGroupTarget_t GrannySetTrackGroupTarget;
static EndControlledAnimation_t GrannyEndControlledAnimation;
static SetModelClock_t GrannySetModelClock;
static NewLocalPose_t GrannyNewLocalPose;
static FreeLocalPose_t GrannyFreeLocalPose;
static SampleModelAnimations_t GrannySampleModelAnimations;
static GetLocalPoseTransform_t GrannyGetLocalPoseTransform;
static FindTrackGroupForModel_t GrannyFindTrackGroupForModel;
static FreeControl_t GrannyFreeControl;
static GetMeshVertexCount_t GrannyGetMeshVertexCount;
static CopyMeshVertices_t GrannyCopyMeshVertices;
static GetMeshIndexCount_t GrannyGetMeshIndexCount;
static CopyMeshIndices_t GrannyCopyMeshIndices;
static const TypeDef *StandardVertexType;

static TypeDef *FileInfoType;
static TypeDef *ModelType;
static TypeDef *SkeletonType;
static TypeDef *BoneType;
static TypeDef *AnimationType;
static TypeDef *TrackGroupType;
static TypeDef *TransformTrackType;
static TypeDef *ArtToolInfoType;



static const void **seen;
static int seen_count;
static int seen_capacity;

static void fail(const char *message, const char *detail)
{
    fprintf(stderr, "error: %s%s%s\n", message, detail ? ": " : "", detail ? detail : "");
    exit(2);
}

static FARPROC need(HMODULE dll, const char *name)
{
    FARPROC proc = GetProcAddress(dll, name);
    if (!proc) {
        fail("granny2.dll has no export", name);
    }
    return proc;
}

static TypeDef *need_type(HMODULE dll, const char *name)
{
    return *(TypeDef **)need(dll, name);
}

static void load_granny(const char *path)
{
    HMODULE dll = LoadLibraryA(path);
    if (!dll) {
        fail("cannot load", path);
    }
    GrannyGetVersionString = (GetVersionString_t)need(dll, "_GrannyGetVersionString@0");
    GrannyReadEntireFileFromMemory = (ReadEntireFileFromMemory_t)need(dll, "_GrannyReadEntireFileFromMemory@8");
    GrannyGetFileInfo = (GetFileInfo_t)need(dll, "_GrannyGetFileInfo@4");
    GrannyFreeFile = (FreeFile_t)need(dll, "_GrannyFreeFile@4");
    GrannyGetMemberTypeSize = (GetMemberTypeSize_t)need(dll, "_GrannyGetMemberTypeSize@4");
    GrannyGetTotalTypeSize = (GetTotalTypeSize_t)need(dll, "_GrannyGetTotalTypeSize@4");
    GrannyInstantiateModel = (InstantiateModel_t)need(dll, "_GrannyInstantiateModel@4");
    GrannyFreeModelInstance = (FreeModelInstance_t)need(dll, "_GrannyFreeModelInstance@4");
    GrannyBeginControlledAnimation = (BeginControlledAnimation_t)need(dll, "_GrannyBeginControlledAnimation@8");
    GrannySetTrackGroupTarget = (SetTrackGroupTarget_t)need(dll, "_GrannySetTrackGroupTarget@12");
    GrannyEndControlledAnimation = (EndControlledAnimation_t)need(dll, "_GrannyEndControlledAnimation@4");
    GrannySetModelClock = (SetModelClock_t)need(dll, "_GrannySetModelClock@8");
    GrannyGetMeshVertexCount = (GetMeshVertexCount_t)need(dll, "_GrannyGetMeshVertexCount@4");
    GrannyCopyMeshVertices = (CopyMeshVertices_t)need(dll, "_GrannyCopyMeshVertices@12");
    GrannyGetMeshIndexCount = (GetMeshIndexCount_t)need(dll, "_GrannyGetMeshIndexCount@4");
    GrannyCopyMeshIndices = (CopyMeshIndices_t)need(dll, "_GrannyCopyMeshIndices@12");
    StandardVertexType = need_type(dll, "GrannyPWNT3432VertexType");
    GrannyNewLocalPose = (NewLocalPose_t)need(dll, "_GrannyNewLocalPose@4");
    GrannyFreeLocalPose = (FreeLocalPose_t)need(dll, "_GrannyFreeLocalPose@4");
    GrannySampleModelAnimations = (SampleModelAnimations_t)need(dll, "_GrannySampleModelAnimations@16");
    GrannyGetLocalPoseTransform = (GetLocalPoseTransform_t)need(dll, "_GrannyGetLocalPoseTransform@8");
    GrannyFindTrackGroupForModel = (FindTrackGroupForModel_t)need(dll, "_GrannyFindTrackGroupForModel@12");
    GrannyFreeControl = (FreeControl_t)need(dll, "_GrannyFreeControl@4");
    FileInfoType = need_type(dll, "GrannyFileInfoType");
    ModelType = need_type(dll, "GrannyModelType");
    SkeletonType = need_type(dll, "GrannySkeletonType");
    BoneType = need_type(dll, "GrannyBoneType");
    AnimationType = need_type(dll, "GrannyAnimationType");
    TrackGroupType = need_type(dll, "GrannyTrackGroupType");
    TransformTrackType = need_type(dll, "GrannyTransformTrackType");
    ArtToolInfoType = need_type(dll, "GrannyArtToolInfoType");
}

static int member_count(const TypeDef *type)
{
    int count = 0;
    while (type[count].Type != M_END) {
        count++;
    }
    return count;
}

static int width_of(const TypeDef *member)
{
    return member->ArrayWidth > 1 ? member->ArrayWidth : 1;
}

static int member_size(const TypeDef *member)
{
    return GrannyGetMemberTypeSize(member);
}

static int struct_size(const TypeDef *type)
{
    int size = 0;
    const TypeDef *member;
    for (member = type; member->Type != M_END; member++) {
        size += member_size(member);
    }
    return size;
}

static void check_size_convention(void)
{
    const TypeDef *member;
    for (member = BoneType; member->Type != M_END; member++) {
        if (member->Type == M_REAL32 && member->ArrayWidth == 16 && member_size(member) != 64) {
            fail("unexpected Granny member size convention", member->Name);
        }
    }
}

static int member_offset(const TypeDef *type, const char *name)
{
    int offset = 0;
    const TypeDef *member;
    for (member = type; member->Type != M_END; member++) {
        if (member->Name && strcmp(member->Name, name) == 0) {
            return offset;
        }
        offset += member_size(member);
    }
    fail("Granny type has no member", name);
    return -1;
}

static int was_seen(const void *pointer)
{
    int index;
    for (index = 0; index < seen_count; index++) {
        if (seen[index] == pointer) {
            return 1;
        }
    }
    if (seen_count == seen_capacity) {
        seen_capacity = seen_capacity ? seen_capacity * 2 : 256;
        seen = (const void **)realloc((void *)seen, seen_capacity * sizeof(*seen));
        if (!seen) {
            fail("out of memory", NULL);
        }
    }
    seen[seen_count++] = pointer;
    return 0;
}

static void write_string(FILE *out, const char *text)
{
    const unsigned char *c;
    if (!text) {
        fputs("null", out);
        return;
    }
    fputc('"', out);
    for (c = (const unsigned char *)text; *c; c++) {
        if (*c == '"' || *c == '\\') {
            fputc('\\', out);
            fputc(*c, out);
        } else if (*c < 0x20 || *c >= 0x7f) {
            fprintf(out, "\\u%04x", *c);
        } else {
            fputc(*c, out);
        }
    }
    fputc('"', out);
}

static void write_float(FILE *out, float value)
{
    if (_finite(value)) {
        fprintf(out, "%.9g", value);
    } else {
        fputs("null", out);
    }
}

static void write_pointer_id(FILE *out, const char *key, const void *pointer)
{
    fprintf(out, "\"%s\":\"%p\"", key, pointer);
}

static void write_struct(FILE *out, const TypeDef *type, const unsigned char *data);
static void write_member(FILE *out, const TypeDef *member, const unsigned char *data);

static void write_layout(FILE *out, const TypeDef *type)
{
    const TypeDef *member;
    fputc('[', out);
    for (member = type; member->Type != M_END; member++) {
        if (member != type) {
            fputc(',', out);
        }
        fputc('[', out);
        write_string(out, member->Name);
        fprintf(out, ",%d,%d]", member->Type, member->ArrayWidth);
    }
    fputc(']', out);
}

static int is_single_scalar(const TypeDef *type)
{
    return type && member_count(type) == 1 && width_of(type) == 1 && type->Type >= M_REAL32 && type->Type <= M_REAL16;
}

static void write_scalar(FILE *out, int kind, const unsigned char *data)
{
    switch (kind) {
    case M_REAL32: write_float(out, *(const float *)data); break;
    case M_INT8:
    case M_BINORMAL_INT8: fprintf(out, "%d", *(const signed char *)data); break;
    case M_UINT8:
    case M_NORMAL_UINT8: fprintf(out, "%u", *(const unsigned char *)data); break;
    case M_INT16:
    case M_BINORMAL_INT16: fprintf(out, "%d", *(const short *)data); break;
    case M_UINT16:
    case M_NORMAL_UINT16:
    case M_REAL16: fprintf(out, "%u", *(const unsigned short *)data); break;
    case M_INT32: fprintf(out, "%d", *(const int *)data); break;
    case M_UINT32: fprintf(out, "%u", *(const unsigned int *)data); break;
    default: fputs("null", out); break;
    }
}

static int scalar_size(int kind)
{
    switch (kind) {
    case M_INT8: case M_UINT8: case M_BINORMAL_INT8: case M_NORMAL_UINT8: return 1;
    case M_INT16: case M_UINT16: case M_BINORMAL_INT16: case M_NORMAL_UINT16: case M_REAL16: return 2;
    default: return 4;
    }
}

static void write_transform(FILE *out, const Transform *t)
{
    int i;
    fprintf(out, "{\"flags\":%u,\"position\":[", t->Flags);
    for (i = 0; i < 3; i++) { if (i) fputc(',', out); write_float(out, t->Position[i]); }
    fputs("],\"orientation\":[", out);
    for (i = 0; i < 4; i++) { if (i) fputc(',', out); write_float(out, t->Orientation[i]); }
    fputs("],\"scale_shear\":[", out);
    for (i = 0; i < 9; i++) { if (i) fputc(',', out); write_float(out, t->ScaleShear[i]); }
    fputs("]}", out);
}

static void write_referenced(FILE *out, const TypeDef *type, const unsigned char *data)
{
    if (!data) {
        fputs("null", out);
        return;
    }
    if (was_seen(data)) {
        fputc('{', out);
        write_pointer_id(out, "$ref", data);
        fputc('}', out);
        return;
    }
    if (!type) {
        fputc('{', out);
        write_pointer_id(out, "$id", data);
        fputs(",\"$untyped\":true}", out);
        return;
    }
    fputc('{', out);
    write_pointer_id(out, "$id", data);
    if (type->Type != M_END) {
        fputc(',', out);
    }
    write_struct(out, type, data);
    fputc('}', out);
}

static void write_inline_array(FILE *out, const TypeDef *type, const unsigned char *data, int count)
{
    int index;
    int stride = struct_size(type);
    if (is_single_scalar(type)) {
        fputc('[', out);
        for (index = 0; index < count; index++) {
            if (index) fputc(',', out);
            write_scalar(out, type->Type, data + index * stride);
        }
        fputc(']', out);
        return;
    }
    fputc('[', out);
    for (index = 0; index < count; index++) {
        if (index) fputc(',', out);
        fputc('{', out);
        write_struct(out, type, data + index * stride);
        fputc('}', out);
    }
    fputc(']', out);
}

static void write_rows(FILE *out, const TypeDef *type, const unsigned char *data, int count)
{
    int index;
    int stride = struct_size(type);
    fputs("{\"$layout\":", out);
    write_layout(out, type);
    fputs(",\"rows\":[", out);
    for (index = 0; index < count; index++) {
        const unsigned char *row = data + index * stride;
        const TypeDef *member;
        int offset = 0;
        if (index) fputc(',', out);
        fputc('[', out);
        for (member = type; member->Type != M_END; member++) {
            if (member != type) fputc(',', out);
            write_member(out, member, row + offset);
            offset += member_size(member);
        }
        fputc(']', out);
    }
    fputs("]}", out);
}

static void write_one(FILE *out, const TypeDef *member, const unsigned char *data)
{
    const void *pointer;
    int count;
    int index;
    switch (member->Type) {
    case M_INLINE:
        fputc('{', out);
        write_struct(out, member->ReferenceType, data);
        fputc('}', out);
        break;
    case M_REFERENCE:
        write_referenced(out, member->ReferenceType, *(const unsigned char **)data);
        break;
    case M_REF_TO_ARRAY:
        count = *(const int *)data;
        pointer = *(const void **)(data + 4);
        if (!pointer || count <= 0) {
            fputs("[]", out);
        } else {
            write_inline_array(out, member->ReferenceType, (const unsigned char *)pointer, count);
        }
        break;
    case M_ARRAY_OF_REFS:
        count = *(const int *)data;
        pointer = *(const void **)(data + 4);
        fputc('[', out);
        for (index = 0; pointer && index < count; index++) {
            if (index) fputc(',', out);
            write_referenced(out, member->ReferenceType, ((const unsigned char **)pointer)[index]);
        }
        fputc(']', out);
        break;
    case M_VARIANT: {
        const TypeDef *type = *(const TypeDef **)data;
        const unsigned char *value = *(const unsigned char **)(data + 4);
        if (!value) {
            fputs("null", out);
        } else if (!type) {
            fputs("{\"$untyped\":true}", out);
        } else {
            fputs("{\"$layout\":", out);
            write_layout(out, type);
            fputs(",\"value\":", out);
            write_referenced(out, type, value);
            fputc('}', out);
        }
        break;
    }
    case M_REF_TO_VARIANT_ARRAY: {
        const TypeDef *type = *(const TypeDef **)data;
        count = *(const int *)(data + 4);
        pointer = *(const void **)(data + 8);
        if (!type || !pointer || count <= 0) {
            fputs("null", out);
        } else {
            write_rows(out, type, (const unsigned char *)pointer, count);
        }
        break;
    }
    case M_STRING:
        write_string(out, *(const char **)data);
        break;
    case M_TRANSFORM:
        write_transform(out, (const Transform *)data);
        break;
    case M_EMPTY_REF:
    case M_UNSUPPORTED:
        fputs("null", out);
        break;
    default:
        write_scalar(out, member->Type, data);
        break;
    }
}

static void write_member(FILE *out, const TypeDef *member, const unsigned char *data)
{
    int width = width_of(member);
    int index;
    int step;
    if (member->ArrayWidth <= 1 || member->Type == M_STRING) {
        write_one(out, member, data);
        return;
    }
    step = member_size(member) / width;
    if (member->Type >= M_REAL32 && member->Type <= M_REAL16) {
        step = scalar_size(member->Type);
    }
    fputc('[', out);
    for (index = 0; index < width; index++) {
        if (index) fputc(',', out);
        write_one(out, member, data + index * step);
    }
    fputc(']', out);
}

static void write_struct(FILE *out, const TypeDef *type, const unsigned char *data)
{
    const TypeDef *member;
    int offset = 0;
    for (member = type; member->Type != M_END; member++) {
        if (member != type) fputc(',', out);
        write_string(out, member->Name ? member->Name : "?");
        fputc(':', out);
        write_member(out, member, data + offset);
        offset += member_size(member);
    }
}

static unsigned char *read_file(const char *path, int *size)
{
    FILE *file = fopen(path, "rb");
    unsigned char *data;
    long length;
    if (!file) fail("cannot open", path);
    fseek(file, 0, SEEK_END);
    length = ftell(file);
    fseek(file, 0, SEEK_SET);
    data = (unsigned char *)malloc(length > 0 ? length : 1);
    if (!data || fread(data, 1, length, file) != (size_t)length) fail("cannot read", path);
    fclose(file);
    *size = (int)length;
    return data;
}

static void *open_granny(const char *path, void **file_out)
{
    int size;
    unsigned char *data = read_file(path, &size);
    void *file = GrannyReadEntireFileFromMemory(size, data);
    void *info;
    if (!file) fail("Granny could not read", path);
    info = GrannyGetFileInfo(file);
    if (!info) fail("Granny file has no file info", path);
    *file_out = file;
    return info;
}

static FILE *open_output(const char *path)
{
    FILE *out = fopen(path, "wb");
    if (!out) fail("cannot write", path);
    setvbuf(out, NULL, _IOFBF, 1 << 20);
    return out;
}

static int command_dump(const char *input, const char *output)
{
    void *file;
    const unsigned char *info = (const unsigned char *)open_granny(input, &file);
    FILE *out = open_output(output);
    fputs("{\"granny_version\":", out);
    write_string(out, GrannyGetVersionString());
    fputs(",\"file_info\":", out);
    write_referenced(out, FileInfoType, info);
    fputs("}\n", out);
    fclose(out);
    return 0;
}

static const unsigned char *array_item(const unsigned char *owner, const TypeDef *type, const char *name, int index, int *count)
{
    int offset = member_offset(type, name);
    const unsigned char **items = *(const unsigned char ***)(owner + offset + 4);
    *count = *(const int *)(owner + offset);
    if (index < 0 || index >= *count || !items) return NULL;
    return items[index];
}

static void write_art_tool(FILE *out, const unsigned char *file_info)
{
    const unsigned char *art = *(const unsigned char **)(file_info + member_offset(FileInfoType, "ArtToolInfo"));
    if (!art) {
        fputs("null", out);
        return;
    }
    fputc('{', out);
    write_struct(out, ArtToolInfoType, art);
    fputc('}', out);
}

static int command_tracks(const char *anim_path, int anim_index, const char *output)
{
    void *anim_file;
    const unsigned char *anim_info = (const unsigned char *)open_granny(anim_path, &anim_file);
    int anim_count, group_count, group, track;
    const unsigned char *animation = array_item(anim_info, FileInfoType, "Animations", anim_index, &anim_count);
    int track_offset = member_offset(TrackGroupType, "TransformTracks");
    int track_stride = struct_size(TransformTrackType);
    int track_name = member_offset(TransformTrackType, "Name");
    FILE *out;
    if (!animation) fail("animation index out of range", anim_path);
    out = open_output(output);
    fputs("{\"animation\":", out);
    write_string(out, *(const char **)(animation + member_offset(AnimationType, "Name")));
    fputs(",\"duration\":", out);
    write_float(out, *(const float *)(animation + member_offset(AnimationType, "Duration")));
    fprintf(out, ",\"animation_count\":%d,\"art_tool\":", anim_count);
    write_art_tool(out, anim_info);
    fputs(",\"track_groups\":[", out);
    array_item(animation, AnimationType, "TrackGroups", 0, &group_count);
    for (group = 0; group < group_count; group++) {
        const unsigned char *track_group = array_item(animation, AnimationType, "TrackGroups", group, &group_count);
        int count = *(const int *)(track_group + track_offset);
        const unsigned char *tracks = *(const unsigned char **)(track_group + track_offset + 4);
        if (group) fputc(',', out);
        fputs("{\"name\":", out);
        write_string(out, *(const char **)(track_group + member_offset(TrackGroupType, "Name")));
        fputs(",\"tracks\":[", out);
        for (track = 0; tracks && track < count; track++) {
            if (track) fputc(',', out);
            write_string(out, *(const char **)(tracks + track * track_stride + track_name));
        }
        fputs("]}", out);
    }
    fputs("]}\n", out);
    fclose(out);
    return 0;
}

static int command_sample(const char *model_path, const char *anim_path, int model_index, int anim_index, float fps, const char *output)
{
    void *model_file;
    void *anim_file;
    const unsigned char *model_info = (const unsigned char *)open_granny(model_path, &model_file);
    const unsigned char *anim_info = (const unsigned char *)open_granny(anim_path, &anim_file);
    int model_count, anim_count, bone_count, track_group, matched, frame_count, frame, bone;
    const unsigned char *model = array_item(model_info, FileInfoType, "Models", model_index, &model_count);
    const unsigned char *animation = array_item(anim_info, FileInfoType, "Animations", anim_index, &anim_count);
    const unsigned char *skeleton;
    const unsigned char *bones;
    const char *model_name;
    float duration, time_step;
    int bone_stride;
    void *instance, *builder, *control, *pose;
    FILE *out;

    if (!model) fail("model index out of range", model_path);
    if (!animation) fail("animation index out of range", anim_path);
    model_name = *(const char **)(model + member_offset(ModelType, "Name"));
    skeleton = *(const unsigned char **)(model + member_offset(ModelType, "Skeleton"));
    if (!skeleton) fail("model has no skeleton", model_path);
    bone_count = *(const int *)(skeleton + member_offset(SkeletonType, "Bones"));
    bones = *(const unsigned char **)(skeleton + member_offset(SkeletonType, "Bones") + 4);
    bone_stride = struct_size(BoneType);
    duration = *(const float *)(animation + member_offset(AnimationType, "Duration"));
    time_step = *(const float *)(animation + member_offset(AnimationType, "TimeStep"));

    track_group = 0;
    matched = GrannyFindTrackGroupForModel(animation, model_name, &track_group) ? 1 : 0;
    if (!matched) track_group = 0;

    instance = GrannyInstantiateModel(model);
    if (!instance) fail("GrannyInstantiateModel failed", model_path);
    builder = GrannyBeginControlledAnimation(0.0f, animation);
    if (!builder) fail("GrannyBeginControlledAnimation failed", anim_path);
    GrannySetTrackGroupTarget(builder, track_group, instance);
    control = GrannyEndControlledAnimation(builder);
    if (!control) fail("animation could not be bound to the model", anim_path);
    pose = GrannyNewLocalPose(bone_count);

    frame_count = (int)ceil(duration * fps - 1e-4) + 1;
    if (frame_count < 1) frame_count = 1;
    out = open_output(output);
    fputs("{\"model\":", out);
    write_string(out, model_name);
    fputs(",\"animation\":", out);
    write_string(out, *(const char **)(animation + member_offset(AnimationType, "Name")));
    fputs(",\"duration\":", out);
    write_float(out, duration);
    fputs(",\"time_step\":", out);
    write_float(out, time_step);
    fputs(",\"model_art_tool\":", out);
    write_art_tool(out, model_info);
    fputs(",\"anim_art_tool\":", out);
    write_art_tool(out, anim_info);
    fprintf(out, ",\"fps\":%g,\"track_group\":%d,\"track_group_matched_by_name\":%s,\"bones\":[", fps, track_group, matched ? "true" : "false");
    for (bone = 0; bone < bone_count; bone++) {
        if (bone) fputc(',', out);
        write_string(out, *(const char **)(bones + bone * bone_stride + member_offset(BoneType, "Name")));
    }
    fputs("],\"tracks\":[", out);
    {
        int group_count;
        const unsigned char *group = array_item(animation, AnimationType, "TrackGroups", track_group, &group_count);
        if (group) {
            int track_offset = member_offset(TrackGroupType, "TransformTracks");
            int track_count = *(const int *)(group + track_offset);
            const unsigned char *tracks = *(const unsigned char **)(group + track_offset + 4);
            int track_stride = struct_size(TransformTrackType);
            int name_offset = member_offset(TransformTrackType, "Name");
            int track;
            for (track = 0; tracks && track < track_count; track++) {
                if (track) fputc(',', out);
                write_string(out, *(const char **)(tracks + track * track_stride + name_offset));
            }
        }
    }
    fputs("],\"times\":[", out);
    for (frame = 0; frame < frame_count; frame++) {
        float t = frame / fps;
        if (t > duration) t = duration;
        if (frame) fputc(',', out);
        write_float(out, t);
    }
    fputs("],\"frames\":[", out);
    for (frame = 0; frame < frame_count; frame++) {
        float t = frame / fps;
        if (t > duration) t = duration;
        GrannySetModelClock(instance, t);
        GrannySampleModelAnimations(instance, 0, bone_count, pose);
        if (frame) fputc(',', out);
        fputc('[', out);
        for (bone = 0; bone < bone_count; bone++) {
            const Transform *transform = GrannyGetLocalPoseTransform(pose, bone);
            int i;
            if (bone) fputc(',', out);
            fputc('[', out);
            for (i = 0; i < 3; i++) { if (i) fputc(',', out); write_float(out, transform->Position[i]); }
            for (i = 0; i < 4; i++) { fputc(',', out); write_float(out, transform->Orientation[i]); }
            for (i = 0; i < 9; i++) { fputc(',', out); write_float(out, transform->ScaleShear[i]); }
            fputc(']', out);
        }
        fputc(']', out);
    }
    fputs("]}\n", out);
    fclose(out);
    GrannyFreeLocalPose(pose);
    GrannyFreeControl(control);
    GrannyFreeModelInstance(instance);
    return 0;
}

static int command_vertices(const char *input, const char *output)
{
    void *file;
    const unsigned char *info = (const unsigned char *)open_granny(input, &file);
    int mesh_count = 0;
    int index;
    int stride = struct_size(StandardVertexType);
    int position = member_offset(StandardVertexType, "Position");
    int weights = member_offset(StandardVertexType, "BoneWeights");
    int bones = member_offset(StandardVertexType, "BoneIndices");
    int normal = member_offset(StandardVertexType, "Normal");
    int uv = member_offset(StandardVertexType, "TextureCoordinates0");
    FILE *out = open_output(output);
    array_item(info, FileInfoType, "Meshes", 0, &mesh_count);
    fputs("{\"meshes\":[", out);
    for (index = 0; index < mesh_count; index++) {
        int count = 0;
        const unsigned char *mesh = array_item(info, FileInfoType, "Meshes", index, &count);
        int vertex_count;
        int index_count;
        unsigned char *buffer;
        unsigned int *indices;
        int row;
        if (index) fputc(',', out);
        if (!mesh) {
            fputs("null", out);
            continue;
        }
        vertex_count = GrannyGetMeshVertexCount(mesh);
        index_count = GrannyGetMeshIndexCount(mesh);
        buffer = (unsigned char *)calloc(vertex_count > 0 ? vertex_count : 1, stride);
        indices = (unsigned int *)calloc(index_count > 0 ? index_count : 1, 4);
        if (!buffer || !indices) fail("out of memory", input);
        if (vertex_count > 0) GrannyCopyMeshVertices(mesh, StandardVertexType, buffer);
        if (index_count > 0) GrannyCopyMeshIndices(mesh, 4, indices);
        fputs("{\"name\":", out);
        write_string(out, *(const char **)mesh);
        fputs(",\"rows\":[", out);
        for (row = 0; row < vertex_count; row++) {
            const unsigned char *v = buffer + row * stride;
            const float *p = (const float *)(v + position);
            const float *n = (const float *)(v + normal);
            const float *t = (const float *)(v + uv);
            if (row) fputc(',', out);
            fprintf(out, "[%g,%g,%g,%u,%u,%u,%u,%u,%u,%u,%u,%g,%g,%g,%g,%g]", p[0], p[1], p[2],
                v[weights], v[weights + 1], v[weights + 2], v[weights + 3], v[bones], v[bones + 1], v[bones + 2], v[bones + 3],
                n[0], n[1], n[2], t[0], t[1]);
        }
        fputs("],\"indices\":[", out);
        for (row = 0; row < index_count; row++) {
            if (row) fputc(',', out);
            fprintf(out, "%u", indices[row]);
        }
        fputs("]}", out);
        free(buffer);
        free(indices);
    }
    fputs("]}\n", out);
    fclose(out);
    return 0;
}

static void print_type(const char *label, const TypeDef *type)
{
    const TypeDef *member;
    int sum = 0;
    printf("%s: total %d\n", label, struct_size(type));
    for (member = type; member->Type != M_END; member++) {
        int size = GrannyGetMemberTypeSize(member);
        printf("  type=%2d width=%2d size=%3d  %s\n", member->Type, member->ArrayWidth, size, member->Name ? member->Name : "?");
        sum += size;
    }
    printf("  sum of member sizes %d\n", sum);
}

static int run(int argc, char **argv)
{
    load_granny(argv[1]);
    if (strcmp(argv[2], "version") == 0) {
        printf("%s\n", GrannyGetVersionString());
        return 0;
    }
    if (strcmp(argv[2], "types") == 0) {
        print_type("FileInfo", FileInfoType);
        print_type("Model", ModelType);
        print_type("Skeleton", SkeletonType);
        print_type("Bone", BoneType);
        print_type("Animation", AnimationType);
        print_type("PWNT3432", StandardVertexType);
        return 0;
    }
    check_size_convention();
    if (strcmp(argv[2], "dump") == 0 && argc == 5) {
        return command_dump(argv[3], argv[4]);
    }
    if (strcmp(argv[2], "vertices") == 0 && argc == 5) {
        return command_vertices(argv[3], argv[4]);
    }
    if (strcmp(argv[2], "tracks") == 0 && argc == 6) {
        return command_tracks(argv[3], atoi(argv[4]), argv[5]);
    }
    if (strcmp(argv[2], "sample") == 0 && argc == 9) {
        return command_sample(argv[3], argv[4], atoi(argv[5]), atoi(argv[6]), (float)atof(argv[7]), argv[8]);
    }
    fail("usage: grn_helper GRANNY2_DLL (version | types | dump IN.gr2 OUT.json | tracks ANIM.gr2 ANIM_INDEX OUT.json | sample MODEL.gr2 ANIM.gr2 MODEL_INDEX ANIM_INDEX FPS OUT.json)", NULL);
    return 2;
}

int main(int argc, char **argv)
{
    int result = 3;
    if (argc < 3) {
        fail("usage: grn_helper GRANNY2_DLL (version | types | dump IN.gr2 OUT.json | tracks ANIM.gr2 ANIM_INDEX OUT.json | sample MODEL.gr2 ANIM.gr2 MODEL_INDEX ANIM_INDEX FPS OUT.json)", NULL);
    }
    __try {
        result = run(argc, argv);
    } __except (EXCEPTION_EXECUTE_HANDLER) {
        fprintf(stderr, "error: crashed with exception 0x%08lx\n", GetExceptionCode());
        result = 3;
    }
    return result;
}
