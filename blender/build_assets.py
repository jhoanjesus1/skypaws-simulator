"""
SkyPaws Simulator - Headless Blender 5.3 Asset Pipeline
Generates:
  - Stylized color palette PNG atlas (single-material UV-mapped low-poly look for Roblox)
  - 15 cute chunky rounded pets across 3 biome eggs
  - 3 biome eggs + pedestals
  - 3 breakables (CoinPile, GemCluster, TreasureChest)
  - 8 environment props (trees, flowers, fence, crystal spire, mushroom, cloud puff, sky arch, star pillar)
  - 3 floating islands (Meadow, Crystal Cave, Cloud Sky)
  - Exported .fbx files organized under assets/exports/
  - Master .blend showcase file under assets/blender/skypaws_assets.blend
  - High-clarity preview renders under assets/previews/

Run headless:
  "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --python blender/build_assets.py
"""

import math
import os
import struct
import zlib
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
ROOT_DIR = os.path.dirname(SCRIPT_DIR)
EXPORT_DIR = os.path.join(ROOT_DIR, "assets", "exports")
PREVIEW_DIR = os.path.join(ROOT_DIR, "assets", "previews")
TEX_PATH = os.path.join(EXPORT_DIR, "textures", "skypaws_palette.png")
BLEND_OUT = os.path.join(ROOT_DIR, "blender", "skypaws_assets.blend")

for sub in ["pets", "eggs", "breakables", "props", "islands", "textures"]:
    os.makedirs(os.path.join(EXPORT_DIR, sub), exist_ok=True)
os.makedirs(PREVIEW_DIR, exist_ok=True)

# ---------------------------------------------------------------------------
# Color Palette (8x8 grid = 64 swatches, 32px each => 256x256 PNG)
# ---------------------------------------------------------------------------
PALETTE = {
    # Row 0: Neutrals & Eyes
    "black": (26, 26, 36),
    "white": (250, 251, 255),
    "cream": (255, 244, 222),
    "pearl": (240, 244, 255),
    "slate": (92, 102, 128),
    "dark_slate": (56, 62, 82),
    "brown": (126, 82, 52),
    "dark_brown": (78, 48, 30),
    # Row 1: Warm & Fur
    "tan": (222, 178, 128),
    "caramel": (182, 118, 66),
    "orange": (255, 138, 62),
    "peach": (255, 198, 166),
    "blush": (255, 146, 172),
    "pink": (255, 108, 162),
    "coral": (255, 112, 108),
    "red": (235, 68, 78),
    # Row 2: Yellows & Golds
    "yellow": (255, 218, 68),
    "gold": (255, 190, 44),
    "dark_gold": (212, 142, 22),
    "lemon": (255, 240, 120),
    "wood": (168, 110, 62),
    "wood_light": (204, 146, 92),
    "sand": (240, 216, 158),
    "amber": (255, 166, 38),
    # Row 3: Greens & Meadow
    "grass": (106, 206, 88),
    "grass_light": (146, 228, 108),
    "grass_dark": (66, 158, 64),
    "mint": (164, 242, 206),
    "teal": (54, 198, 186),
    "leaf": (82, 188, 92),
    "forest": (44, 124, 68),
    "clover": (118, 224, 126),
    # Row 4: Blues & Sky
    "sky": (122, 208, 255),
    "sky_light": (192, 234, 255),
    "blue": (68, 142, 248),
    "royal_blue": (56, 98, 214),
    "navy": (44, 52, 102),
    "cyan": (76, 242, 248),
    "aqua": (98, 228, 216),
    "periwinkle": (148, 172, 255),
    # Row 5: Purples & Crystal
    "lavender": (196, 162, 255),
    "purple": (144, 86, 236),
    "plum": (94, 56, 148),
    "indigo": (68, 52, 138),
    "magenta": (232, 82, 214),
    "rose_quartz": (255, 164, 218),
    "amethyst": (172, 104, 255),
    "deep_rock": (74, 68, 104),
    # Row 6: Cloud & Marble & Accents
    "cloud": (244, 248, 255),
    "cloud_shade": (208, 222, 248),
    "marble": (236, 232, 246),
    "dirt": (148, 102, 68),
    "dirt_dark": (106, 70, 48),
    "rock": (118, 124, 142),
    "rock_light": (156, 162, 180),
    "star_glow": (255, 246, 168),
    # Row 7: Extra Pastels & Rainbow
    "rainbow_p": (255, 152, 206),
    "rainbow_b": (132, 224, 255),
    "rainbow_y": (255, 236, 128),
    "rainbow_g": (146, 246, 174),
    "frost": (212, 240, 255),
    "ice": (152, 216, 255),
    "wing": (218, 244, 255),
    "bronze": (178, 106, 62),
}

PALETTE_KEYS = list(PALETTE.keys())
PALETTE_INDEX = {k: i for i, k in enumerate(PALETTE_KEYS)}


def write_png_rgba(filepath, width, height, pixels_rgba):
    """Pure-Python PNG writer (no PIL dependency)."""
    def chunk(ctype, data):
        c = ctype + data
        return struct.pack(">I", len(data)) + c + struct.pack(">I", zlib.crc32(c) & 0xFFFFFFFF)

    raw = bytearray()
    stride = width * 4
    for y in range(height):
        raw.append(0)
        start = y * stride
        raw.extend(pixels_rgba[start:start + stride])

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    idat = zlib.compress(bytes(raw), level=9)
    with open(filepath, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n")
        f.write(chunk(b"IHDR", ihdr))
        f.write(chunk(b"IDAT", idat))
        f.write(chunk(b"IEND", b""))


def generate_palette_png(path):
    grid = 8
    cell = 32
    size = grid * cell
    pixels = bytearray(size * size * 4)
    for idx, key in enumerate(PALETTE_KEYS):
        r, g, b = PALETTE[key]
        gx = idx % grid
        gy = idx // grid
        for py in range(cell):
            for px in range(cell):
                x = gx * cell + px
                y = gy * cell + py
                off = (y * size + x) * 4
                pixels[off] = r
                pixels[off + 1] = g
                pixels[off + 2] = b
                pixels[off + 3] = 255
    write_png_rgba(path, size, size, pixels)


def swatch_uv(color_name):
    idx = PALETTE_INDEX[color_name]
    grid = 8
    gx = idx % grid
    gy = idx // grid
    u = (gx + 0.5) / grid
    # PNG row 0 is top, Blender UV v=1 is top
    v = 1.0 - (gy + 0.5) / grid
    return (u, v)


# ---------------------------------------------------------------------------
# Blender Scene & Material Helpers
# ---------------------------------------------------------------------------
def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = 'METRIC'
    scene.unit_settings.scale_length = 1.0


def make_palette_material(tex_path):
    mat = bpy.data.materials.new(name="SkyPawsPalette")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = 0.42
    tex = nt.nodes.new("ShaderNodeTexImage")
    img = bpy.data.images.load(tex_path, check_existing=True)
    img.pack()
    tex.image = img
    tex.interpolation = 'Closest'
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return mat


def get_collection(name):
    if name in bpy.data.collections:
        return bpy.data.collections[name]
    col = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(col)
    return col


class MeshBuilder:
    """Clean procedural bmesh builder with automatic UV swatch assignment."""

    def __init__(self, name, material, collection):
        self.name = name
        self.material = material
        self.collection = collection
        self.bm = bmesh.new()
        self.uv_layer = self.bm.loops.layers.uv.new("UVMap")

    def _apply_uv_and_transform(self, verts, color, loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
        mat = (
            Matrix.Translation(Vector(loc))
            @ Euler(rot, 'XYZ').to_matrix().to_4x4()
            @ Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0))
        )
        bmesh.ops.transform(self.bm, matrix=mat, verts=verts)
        uv = swatch_uv(color)
        vset = set(verts)
        for f in self.bm.faces:
            if all(v in vset for v in f.verts):
                for loop in f.loops:
                    loop[self.uv_layer].uv = uv
                f.smooth = True

    def box(self, color, size=(1, 1, 1), loc=(0, 0, 0), rot=(0, 0, 0), bevel=0.08, segs=2, smooth=True):
        prev_verts = set(self.bm.verts)
        prev_faces = set(self.bm.faces)
        ret = bmesh.ops.create_cube(self.bm, size=1.0)
        verts = list(ret["verts"])
        bmesh.ops.scale(self.bm, vec=Vector(size), verts=verts)
        if bevel > 0.0:
            vset = set(verts)
            edges = [e for e in self.bm.edges if e.verts[0] in vset and e.verts[1] in vset]
            bmesh.ops.bevel(
                self.bm,
                geom=edges,
                offset=bevel,
                offset_type='OFFSET',
                segments=segs,
                profile=0.5,
                affect='EDGES',
                clamp_overlap=True,
            )
        new_verts = [v for v in self.bm.verts if v not in prev_verts and v.is_valid]
        new_faces = [f for f in self.bm.faces if f not in prev_faces and f.is_valid]
        mat = Matrix.Translation(Vector(loc)) @ Euler(rot, 'XYZ').to_matrix().to_4x4()
        bmesh.ops.transform(self.bm, matrix=mat, verts=new_verts)
        uv = swatch_uv(color)
        for f in new_faces:
            for loop in f.loops:
                loop[self.uv_layer].uv = uv
            f.smooth = smooth
        return new_verts

    def sphere(self, color, radius=0.5, loc=(0, 0, 0), scale=(1, 1, 1), rot=(0, 0, 0), segs=16, rings=10, smooth=True):
        ret = bmesh.ops.create_uvsphere(self.bm, u_segments=segs, v_segments=rings, radius=radius)
        verts = list(ret["verts"])
        mat = (
            Matrix.Translation(Vector(loc))
            @ Euler(rot, 'XYZ').to_matrix().to_4x4()
            @ Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0))
        )
        bmesh.ops.transform(self.bm, matrix=mat, verts=verts)
        uv = swatch_uv(color)
        vset = set(verts)
        for f in self.bm.faces:
            if all(v in vset for v in f.verts):
                for loop in f.loops:
                    loop[self.uv_layer].uv = uv
                f.smooth = smooth
        return verts

    def cone(self, color, r1=0.3, r2=0.0, depth=0.6, loc=(0, 0, 0), rot=(0, 0, 0), segs=10, smooth=False):
        ret = bmesh.ops.create_cone(
            self.bm,
            cap_ends=True,
            cap_tris=False,
            segments=segs,
            radius1=r1,
            radius2=r2,
            depth=depth,
        )
        verts = list(ret["verts"])
        mat = Matrix.Translation(Vector(loc)) @ Euler(rot, 'XYZ').to_matrix().to_4x4()
        bmesh.ops.transform(self.bm, matrix=mat, verts=verts)
        uv = swatch_uv(color)
        vset = set(verts)
        for f in self.bm.faces:
            if all(v in vset for v in f.verts):
                for loop in f.loops:
                    loop[self.uv_layer].uv = uv
                f.smooth = smooth
        return verts

    def cyl(self, color, radius=0.2, depth=0.5, loc=(0, 0, 0), rot=(0, 0, 0), segs=12, smooth=True):
        return self.cone(color, r1=radius, r2=radius, depth=depth, loc=loc, rot=rot, segs=segs, smooth=smooth)

    def torus(self, color, major=0.45, minor=0.06, loc=(0, 0, 0), rot=(0, 0, 0), segs=20, ring_segs=8):
        verts = []
        rot_m = Euler(rot, 'XYZ').to_matrix().to_4x4()
        tr_m = Matrix.Translation(Vector(loc)) @ rot_m
        rings = []
        for i in range(segs):
            a = 2.0 * math.pi * i / segs
            ca, sa = math.cos(a), math.sin(a)
            ring = []
            for j in range(ring_segs):
                b = 2.0 * math.pi * j / ring_segs
                cb, sb = math.cos(b), math.sin(b)
                r = major + minor * cb
                p = Vector((r * ca, r * sa, minor * sb))
                ring.append(self.bm.verts.new(tr_m @ p))
                verts.append(ring[-1])
            rings.append(ring)
        uv = swatch_uv(color)
        for i in range(segs):
            r0 = rings[i]
            r1 = rings[(i + 1) % segs]
            for j in range(ring_segs):
                j1 = (j + 1) % ring_segs
                f = self.bm.faces.new((r0[j], r1[j], r1[j1], r0[j1]))
                f.smooth = True
                for loop in f.loops:
                    loop[self.uv_layer].uv = uv
        return verts

    def add_cute_face(self, y_front=-0.52, z_eye=0.66, eye_sep=0.22, eye_r=0.09,
                      cheek_color="blush", nose_color="pink", nose_r=0.055,
                      has_nose=True, has_cheeks=True):
        # Eyes + white sparkle highlights facing -Y
        for sx in (-1, 1):
            self.sphere("black", radius=eye_r, loc=(sx * eye_sep, y_front, z_eye), scale=(1.0, 0.55, 1.12), segs=12, rings=8)
            self.sphere("white", radius=eye_r * 0.36, loc=(sx * eye_sep + sx * 0.024, y_front - eye_r * 0.5, z_eye + eye_r * 0.36), segs=8, rings=6)
            if has_cheeks:
                self.sphere(cheek_color, radius=eye_r * 0.92, loc=(sx * (eye_sep + 0.12), y_front + 0.015, z_eye - 0.12), scale=(1.15, 0.35, 0.68), segs=10, rings=6)
        if has_nose:
            self.sphere(nose_color, radius=nose_r, loc=(0, y_front - 0.02, z_eye - 0.085), scale=(1.2, 0.72, 0.85), segs=10, rings=6)

    def add_stubby_feet(self, color, x_off=0.28, y_front=-0.22, y_back=0.22, z=0.1, rx=0.15, ry=0.19, rz=0.12):
        for sx in (-1, 1):
            for yy in (y_front, y_back):
                self.sphere(color, radius=1.0, loc=(sx * x_off, yy, z), scale=(rx, ry, rz), segs=10, rings=7)

    def finalize(self, ground=True):
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        if ground and self.bm.verts:
            min_z = min(v.co.z for v in self.bm.verts)
            if abs(min_z) > 1e-4:
                bmesh.ops.translate(self.bm, verts=self.bm.verts, vec=Vector((0, 0, -min_z)))
        mesh = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(mesh)
        self.bm.free()
        mesh.materials.append(self.material)
        obj = bpy.data.objects.new(self.name, mesh)
        self.collection.objects.link(obj)
        return obj


# ---------------------------------------------------------------------------
# 15 Pets (Chunky Cute Low-Poly Style)
# ---------------------------------------------------------------------------
def build_pet_sunpup(mat, col):
    b = MeshBuilder("SunPup", mat, col)
    b.box("cream", (1.02, 0.96, 0.92), (0, 0, 0.56), bevel=0.22, segs=3)
    b.sphere("white", 0.32, (0, -0.34, 0.42), scale=(1.1, 0.6, 0.85))  # chest fluff
    b.add_stubby_feet("tan", x_off=0.28, y_front=-0.22, y_back=0.24, z=0.1, rx=0.14, ry=0.18, rz=0.12)
    # Floppy ears
    for sx in (-1, 1):
        b.box("caramel", (0.24, 0.34, 0.48), (sx * 0.56, -0.02, 0.72), rot=(0.15, sx * -0.28, 0), bevel=0.08, segs=2)
    # Collar + bell
    b.box("orange", (0.86, 0.82, 0.14), (0, 0, 0.24), bevel=0.04, segs=1)
    b.sphere("gold", 0.095, (0, -0.44, 0.22), segs=10, rings=7)
    # Snout + face
    b.sphere("white", 0.2, (0, -0.47, 0.5), scale=(1.2, 0.65, 0.78), segs=12, rings=8)
    b.add_cute_face(y_front=-0.49, z_eye=0.66, eye_sep=0.22, nose_color="dark_brown", nose_r=0.065)
    # Curled tail
    b.box("caramel", (0.2, 0.32, 0.34), (0, 0.54, 0.66), rot=(-0.45, 0, 0), bevel=0.08, segs=2)
    b.sphere("white", 0.13, (0, 0.58, 0.84), segs=10, rings=7)
    return b.finalize()


def build_pet_bramblebun(mat, col):
    b = MeshBuilder("BrambleBun", mat, col)
    b.box("cream", (0.98, 0.94, 0.92), (0, 0, 0.56), bevel=0.26, segs=3)
    b.add_stubby_feet("peach", x_off=0.26, y_front=-0.22, y_back=0.22, z=0.09, rx=0.14, ry=0.2, rz=0.11)
    # Tall ears + pink inner pads
    for sx in (-1, 1):
        tilt = 0.14 if sx == 1 else -0.14
        b.box("cream", (0.25, 0.18, 0.68), (sx * 0.26, 0.02, 1.24), rot=(0.08, tilt, 0), bevel=0.09, segs=2)
        b.box("blush", (0.14, 0.06, 0.46), (sx * 0.26, -0.06, 1.22), rot=(0.08, tilt, 0), bevel=0.02, segs=1)
    # Sprout leaf
    b.cyl("forest", 0.03, 0.22, (0, -0.04, 1.1), rot=(0.1, 0, 0), segs=8)
    b.sphere("grass_light", 0.13, (0.1, -0.04, 1.2), scale=(1.2, 0.55, 0.35), rot=(0, -0.45, 0), segs=10, rings=6)
    b.sphere("grass", 0.11, (-0.09, -0.04, 1.19), scale=(1.1, 0.5, 0.35), rot=(0, 0.5, 0), segs=10, rings=6)
    # Cotton tail
    b.sphere("white", 0.24, (0, 0.52, 0.46), segs=12, rings=8)
    b.add_cute_face(y_front=-0.48, z_eye=0.64, eye_sep=0.21, nose_color="pink", nose_r=0.055)
    return b.finalize()


def build_pet_clovercat(mat, col):
    b = MeshBuilder("CloverCat", mat, col)
    b.box("white", (0.98, 0.94, 0.88), (0, 0, 0.54), bevel=0.21, segs=3)
    b.box("mint", (0.64, 0.22, 0.16), (0, -0.34, 0.92), bevel=0.05, segs=1)  # sleek forehead stripe
    b.add_stubby_feet("mint", x_off=0.26, y_front=-0.22, y_back=0.22, z=0.09, rx=0.13, ry=0.17, rz=0.11)
    # Pointy cat ears
    for sx in (-1, 1):
        b.cone("white", r1=0.2, r2=0.02, depth=0.38, loc=(sx * 0.32, 0.0, 1.09), rot=(0, sx * 0.22, 0), segs=4, smooth=False)
        b.cone("blush", r1=0.11, r2=0.01, depth=0.24, loc=(sx * 0.32, -0.06, 1.07), rot=(0, sx * 0.22, 0), segs=4, smooth=False)
    # Whiskers
    for sx in (-1, 1):
        for sz, ang in ((0.54, 0.14), (0.48, -0.1)):
            b.cyl("slate", 0.018, 0.26, (sx * 0.44, -0.45, sz), rot=(0, math.pi / 2 + sx * ang, 0), segs=6)
    # Clover gem charm
    b.sphere("clover", 0.09, (0, -0.47, 0.86), segs=10, rings=7)
    # Curved upright tail
    b.box("mint", (0.18, 0.18, 0.58), (0, 0.54, 0.72), rot=(-0.22, 0, 0), bevel=0.07, segs=2)
    b.sphere("white", 0.11, (0, 0.62, 1.02), segs=10, rings=7)
    b.add_cute_face(y_front=-0.48, z_eye=0.62, eye_sep=0.22, nose_color="pink", nose_r=0.05)
    return b.finalize()


def build_pet_dewyfox(mat, col):
    b = MeshBuilder("DewyFox", mat, col)
    b.box("orange", (1.0, 0.96, 0.9), (0, 0, 0.56), bevel=0.2, segs=3)
    b.sphere("cream", 0.38, (0, -0.32, 0.38), scale=(1.1, 0.65, 0.85), segs=12, rings=8)
    b.add_stubby_feet("dark_brown", x_off=0.28, y_front=-0.22, y_back=0.22, z=0.09, rx=0.13, ry=0.18, rz=0.11)
    # Big fox ears with dark tips
    for sx in (-1, 1):
        b.cone("orange", r1=0.24, r2=0.03, depth=0.52, loc=(sx * 0.35, 0.02, 1.15), rot=(0.06, sx * 0.25, 0), segs=5, smooth=False)
        b.cone("dark_brown", r1=0.11, r2=0.02, depth=0.2, loc=(sx * 0.4, 0.02, 1.32), rot=(0.06, sx * 0.25, 0), segs=5, smooth=False)
        b.cone("cream", r1=0.12, r2=0.02, depth=0.32, loc=(sx * 0.34, -0.06, 1.1), rot=(0.06, sx * 0.25, 0), segs=4, smooth=False)
    # Forehead dewdrop crystal
    b.cone("cyan", r1=0.09, r2=0.0, depth=0.22, loc=(0, -0.45, 0.87), rot=(0.2, 0, 0), segs=6, smooth=False)
    # Big fluffy tail
    b.sphere("orange", 0.33, (0.04, 0.62, 0.62), scale=(0.85, 1.25, 0.95), rot=(0.35, 0, 0), segs=12, rings=8)
    b.sphere("white", 0.22, (0.05, 0.84, 0.82), scale=(0.95, 1.05, 0.95), segs=12, rings=8)
    b.sphere("white", 0.2, (0, -0.48, 0.48), scale=(1.25, 0.72, 0.72), segs=12, rings=8)
    b.add_cute_face(y_front=-0.49, z_eye=0.66, eye_sep=0.22, nose_color="black", nose_r=0.06)
    return b.finalize()


def build_pet_gildedbee(mat, col):
    b = MeshBuilder("GildedBee", mat, col)
    b.sphere("yellow", 0.56, (0, 0, 0.64), scale=(0.98, 1.18, 0.92), segs=16, rings=12)
    # Stripes
    for yy, rad in ((0.06, 0.555), (0.3, 0.49)):
        b.cyl("dark_brown", rad, 0.14, (0, yy, 0.64), rot=(math.pi / 2, 0, 0), segs=16)
    # Stinger
    b.cone("dark_brown", r1=0.14, r2=0.0, depth=0.28, loc=(0, 0.72, 0.62), rot=(-math.pi / 2, 0, 0), segs=10)
    # Wings
    for sx in (-1, 1):
        b.sphere("wing", 0.36, (sx * 0.46, 0.08, 1.04), scale=(1.15, 0.72, 0.16), rot=(0.25, sx * -0.42, sx * 0.2), segs=12, rings=8)
    # Antennae + gold bobbles
    for sx in (-1, 1):
        b.cyl("dark_brown", 0.032, 0.32, (sx * 0.2, -0.32, 1.16), rot=(-0.38, sx * 0.22, 0), segs=8)
        b.sphere("gold", 0.085, (sx * 0.26, -0.42, 1.3), segs=10, rings=7)
    b.add_cute_face(y_front=-0.62, z_eye=0.68, eye_sep=0.22, nose_color="amber", nose_r=0.04, has_nose=False)
    return b.finalize()


def build_pet_geomole(mat, col):
    b = MeshBuilder("GeoMole", mat, col)
    b.box("brown", (1.04, 1.0, 0.88), (0, 0, 0.5), bevel=0.24, segs=3)
    b.sphere("cream", 0.28, (0, -0.44, 0.46), scale=(1.2, 0.72, 0.82), segs=12, rings=8)
    # Digging claws
    for sx in (-1, 1):
        b.sphere("tan", 0.18, (sx * 0.42, -0.26, 0.16), scale=(1.1, 1.25, 0.65), segs=10, rings=6)
        b.sphere("tan", 0.15, (sx * 0.3, 0.28, 0.12), scale=(1.0, 1.2, 0.65), segs=10, rings=6)
    # Glowing cyan crystal crown
    b.cone("cyan", r1=0.16, r2=0.0, depth=0.52, loc=(0, -0.02, 1.14), rot=(0.08, 0, 0), segs=6, smooth=False)
    b.cone("aqua", r1=0.11, r2=0.0, depth=0.36, loc=(0.18, 0.04, 1.04), rot=(0.1, -0.42, 0), segs=6, smooth=False)
    b.cone("blue", r1=0.1, r2=0.0, depth=0.34, loc=(-0.19, 0.02, 1.02), rot=(-0.1, 0.48, 0), segs=6, smooth=False)
    b.add_cute_face(y_front=-0.51, z_eye=0.64, eye_sep=0.24, eye_r=0.08, nose_color="pink", nose_r=0.085)
    return b.finalize()


def build_pet_prismfrog(mat, col):
    b = MeshBuilder("PrismFrog", mat, col)
    b.box("aqua", (1.12, 0.96, 0.76), (0, 0, 0.46), bevel=0.24, segs=3)
    b.sphere("mint", 0.42, (0, -0.28, 0.32), scale=(1.18, 0.65, 0.72), segs=12, rings=8)
    # Big top eyes
    for sx in (-1, 1):
        b.sphere("aqua", 0.22, (sx * 0.32, -0.18, 0.88), segs=12, rings=8)
        b.sphere("black", 0.12, (sx * 0.32, -0.35, 0.9), scale=(1.0, 0.6, 1.08), segs=10, rings=7)
        b.sphere("white", 0.045, (sx * 0.32 + sx * 0.03, -0.41, 0.94), segs=8, rings=6)
    # Amethyst dorsal gems
    for yy, sc in ((0.06, 1.0), (0.28, 0.78)):
        b.cone("amethyst", r1=0.11 * sc, r2=0.0, depth=0.3 * sc, loc=(0, yy, 0.88), rot=(-0.25, 0, 0), segs=5, smooth=False)
    # Webbed feet
    for sx in (-1, 1):
        b.box("teal", (0.26, 0.32, 0.1), (sx * 0.46, -0.26, 0.06), bevel=0.04, segs=1)
        b.box("teal", (0.3, 0.36, 0.12), (sx * 0.5, 0.22, 0.08), bevel=0.05, segs=1)
    # Cheeks
    for sx in (-1, 1):
        b.sphere("rose_quartz", 0.095, (sx * 0.38, -0.48, 0.5), scale=(1.2, 0.35, 0.68), segs=10, rings=6)
    return b.finalize()


def build_pet_quartzbat(mat, col):
    b = MeshBuilder("QuartzBat", mat, col)
    b.box("plum", (0.94, 0.88, 0.88), (0, 0, 0.62), bevel=0.22, segs=3)
    b.sphere("lavender", 0.3, (0, -0.32, 0.46), scale=(1.05, 0.55, 0.92), segs=12, rings=8)
    # Big bat ears
    for sx in (-1, 1):
        b.cone("plum", r1=0.22, r2=0.02, depth=0.46, loc=(sx * 0.3, 0.0, 1.2), rot=(0, sx * 0.2, 0), segs=4, smooth=False)
        b.cone("rose_quartz", r1=0.12, r2=0.01, depth=0.3, loc=(sx * 0.3, -0.06, 1.17), rot=(0, sx * 0.2, 0), segs=4, smooth=False)
    # Wings
    for sx in (-1, 1):
        b.box("indigo", (0.58, 0.1, 0.46), (sx * 0.72, 0.08, 0.72), rot=(0.1, sx * -0.32, sx * 0.18), bevel=0.03, segs=1, smooth=False)
        b.cone("rose_quartz", r1=0.14, r2=0.0, depth=0.28, loc=(sx * 0.98, 0.08, 0.92), rot=(0, sx * -0.8, 0), segs=4, smooth=False)
    # Tiny cute fangs
    for sx in (-1, 1):
        b.cone("white", r1=0.04, r2=0.0, depth=0.12, loc=(sx * 0.1, -0.45, 0.51), rot=(math.pi, 0, 0), segs=6)
    b.add_cute_face(y_front=-0.45, z_eye=0.69, eye_sep=0.22, cheek_color="magenta", has_nose=False)
    return b.finalize()


def build_pet_amethystowl(mat, col):
    b = MeshBuilder("AmethystOwl", mat, col)
    b.sphere("purple", 0.55, (0, 0, 0.62), scale=(0.98, 0.92, 1.05), segs=16, rings=12)
    b.sphere("cream", 0.38, (0, -0.34, 0.64), scale=(1.1, 0.52, 0.85), segs=12, rings=8)
    b.sphere("lavender", 0.28, (0, -0.42, 0.36), scale=(1.0, 0.42, 0.85), segs=10, rings=7)
    # Ear tufts
    for sx in (-1, 1):
        b.cone("amethyst", r1=0.16, r2=0.01, depth=0.34, loc=(sx * 0.32, 0.02, 1.12), rot=(0, sx * 0.36, 0), segs=5, smooth=False)
    # Golden beak
    b.cone("gold", r1=0.095, r2=0.0, depth=0.2, loc=(0, -0.54, 0.6), rot=(-math.pi / 2 + 0.15, 0, 0), segs=4, smooth=False)
    # Wings + feet
    for sx in (-1, 1):
        b.sphere("indigo", 0.26, (sx * 0.52, 0.04, 0.56), scale=(0.45, 1.15, 1.25), rot=(0.1, sx * 0.2, 0), segs=10, rings=7)
        b.box("gold", (0.18, 0.22, 0.09), (sx * 0.2, -0.1, 0.05), bevel=0.03, segs=1)
    # Tail feathers
    b.box("indigo", (0.38, 0.24, 0.12), (0, 0.48, 0.34), rot=(-0.45, 0, 0), bevel=0.04, segs=1)
    b.add_cute_face(y_front=-0.52, z_eye=0.71, eye_sep=0.2, eye_r=0.095, cheek_color="rose_quartz", has_nose=False)
    return b.finalize()


def build_pet_opaldragon(mat, col):
    b = MeshBuilder("OpalDragon", mat, col)
    b.box("teal", (1.02, 1.0, 0.94), (0, 0, 0.56), bevel=0.22, segs=3)
    b.sphere("lavender", 0.36, (0, -0.34, 0.42), scale=(1.05, 0.58, 0.85), segs=12, rings=8)
    b.add_stubby_feet("royal_blue", x_off=0.29, y_front=-0.22, y_back=0.22, z=0.1, rx=0.15, ry=0.19, rz=0.12)
    # Swept horns
    for sx in (-1, 1):
        b.cone("gold", r1=0.12, r2=0.02, depth=0.46, loc=(sx * 0.32, 0.08, 1.18), rot=(-0.42, sx * 0.26, 0), segs=7, smooth=False)
    # Spine crystals
    for yy, zz, h in ((0.06, 1.06, 0.26), (0.34, 0.94, 0.22), (0.56, 0.72, 0.2)):
        b.cone("rose_quartz", r1=0.09, r2=0.0, depth=h, loc=(0, yy, zz), rot=(-0.4, 0, 0), segs=5, smooth=False)
    # Dragon wings
    for sx in (-1, 1):
        b.box("amethyst", (0.54, 0.1, 0.48), (sx * 0.72, 0.12, 0.78), rot=(0.18, sx * -0.35, sx * 0.22), bevel=0.03, segs=1, smooth=False)
        b.box("cyan", (0.38, 0.06, 0.26), (sx * 0.78, 0.14, 0.74), rot=(0.18, sx * -0.35, sx * 0.22), bevel=0.02, segs=1, smooth=False)
    # Thick tail with crystal diamond tip
    b.box("teal", (0.28, 0.5, 0.26), (0, 0.66, 0.46), rot=(-0.18, 0, 0), bevel=0.09, segs=2)
    b.cone("cyan", r1=0.16, r2=0.0, depth=0.3, loc=(0, 0.96, 0.52), rot=(-math.pi / 2 + 0.2, 0, 0), segs=5, smooth=False)
    b.add_cute_face(y_front=-0.51, z_eye=0.68, eye_sep=0.23, cheek_color="rose_quartz", nose_color="cyan", nose_r=0.05)
    return b.finalize()


def build_pet_fluffsheep(mat, col):
    b = MeshBuilder("FluffSheep", mat, col)
    # Multi-puff wool cloud body
    b.sphere("cloud", 0.52, (0, 0.04, 0.6), scale=(1.08, 1.12, 0.96), segs=14, rings=10)
    for lx, ly, lz, r in (
        (-0.34, 0.08, 0.74, 0.28), (0.34, 0.08, 0.74, 0.28),
        (0, 0.18, 0.95, 0.29), (-0.28, 0.36, 0.56, 0.25), (0.28, 0.36, 0.56, 0.25),
        (0, -0.1, 1.04, 0.24), (0, 0.52, 0.54, 0.22)
    ):
        b.sphere("white", r, (lx, ly, lz), segs=10, rings=7)
    # Sky-blue face & ears & hooves
    b.box("sky_light", (0.64, 0.44, 0.56), (0, -0.44, 0.58), bevel=0.16, segs=2)
    for sx in (-1, 1):
        b.box("sky", (0.24, 0.14, 0.14), (sx * 0.42, -0.36, 0.68), rot=(0, sx * -0.35, 0), bevel=0.05, segs=1)
        for yy in (-0.2, 0.24):
            b.cyl("sky", 0.1, 0.22, (sx * 0.26, yy, 0.12), segs=10)
    # Gold bell
    b.sphere("gold", 0.095, (0, -0.62, 0.32), segs=10, rings=7)
    b.add_cute_face(y_front=-0.65, z_eye=0.63, eye_sep=0.16, eye_r=0.075, nose_color="pink", nose_r=0.045)
    return b.finalize()


def build_pet_breezebird(mat, col):
    b = MeshBuilder("BreezeBird", mat, col)
    b.sphere("periwinkle", 0.52, (0, 0, 0.6), scale=(0.98, 1.05, 0.96), segs=16, rings=12)
    b.sphere("cloud", 0.39, (0, -0.28, 0.48), scale=(0.98, 0.68, 0.85), segs=12, rings=8)
    # Crest feathers
    b.cone("gold", r1=0.08, r2=0.0, depth=0.34, loc=(0, -0.08, 1.18), rot=(-0.2, 0, 0), segs=6)
    b.cone("sky_light", r1=0.07, r2=0.0, depth=0.26, loc=(0.12, -0.02, 1.12), rot=(-0.3, -0.32, 0), segs=6)
    # Wings + tail ribbons
    for sx in (-1, 1):
        b.sphere("sky", 0.28, (sx * 0.5, 0.04, 0.62), scale=(0.45, 1.25, 0.78), rot=(0.2, sx * -0.45, 0), segs=10, rings=7)
        b.box("sky_light", (0.12, 0.46, 0.08), (sx * 0.14, 0.64, 0.56), rot=(0.35, 0, sx * 0.2), bevel=0.03, segs=1)
        b.box("gold", (0.14, 0.22, 0.08), (sx * 0.18, -0.08, 0.05), bevel=0.03, segs=1)
    b.cone("gold", r1=0.095, r2=0.0, depth=0.22, loc=(0, -0.56, 0.56), rot=(-math.pi / 2, 0, 0), segs=5, smooth=False)
    b.add_cute_face(y_front=-0.49, z_eye=0.68, eye_sep=0.21, cheek_color="blush", has_nose=False)
    return b.finalize()


def build_pet_haloseal(mat, col):
    b = MeshBuilder("HaloSeal", mat, col)
    b.sphere("pearl", 0.52, (0, 0, 0.52), scale=(1.02, 1.24, 0.88), segs=16, rings=12)
    b.sphere("cloud", 0.34, (0, -0.36, 0.42), scale=(1.05, 0.62, 0.74), segs=12, rings=8)
    # Side flippers + tail fin
    for sx in (-1, 1):
        b.sphere("sky_light", 0.26, (sx * 0.54, -0.06, 0.26), scale=(1.25, 0.68, 0.34), rot=(0, sx * 0.28, sx * -0.32), segs=10, rings=6)
    b.box("sky_light", (0.48, 0.26, 0.12), (0, 0.68, 0.38), rot=(0.25, 0, 0), bevel=0.05, segs=1)
    # Floating golden halo
    b.torus("gold", major=0.34, minor=0.048, loc=(0, 0, 1.18), rot=(0.12, 0, 0), segs=22, ring_segs=8)
    b.add_cute_face(y_front=-0.62, z_eye=0.58, eye_sep=0.22, nose_color="sky", nose_r=0.06)
    return b.finalize()


def build_pet_cometkitsune(mat, col):
    b = MeshBuilder("CometKitsune", mat, col)
    b.box("white", (1.0, 0.96, 0.9), (0, 0, 0.56), bevel=0.22, segs=3)
    b.sphere("coral", 0.34, (0, -0.34, 0.4), scale=(1.1, 0.6, 0.8), segs=12, rings=8)
    b.add_stubby_feet("coral", x_off=0.27, y_front=-0.22, y_back=0.22, z=0.09, rx=0.14, ry=0.18, rz=0.11)
    # Tall celestial ears
    for sx in (-1, 1):
        b.cone("white", r1=0.23, r2=0.02, depth=0.56, loc=(sx * 0.34, 0.02, 1.18), rot=(0.06, sx * 0.24, 0), segs=5, smooth=False)
        b.cone("coral", r1=0.12, r2=0.01, depth=0.38, loc=(sx * 0.34, -0.05, 1.13), rot=(0.06, sx * 0.24, 0), segs=5, smooth=False)
    # Star forehead mark
    b.sphere("star_glow", 0.085, (0, -0.47, 0.86), scale=(1.0, 0.4, 1.0), segs=10, rings=6)
    # Three fanned tails
    for ang in (-0.52, 0.0, 0.52):
        tx = math.sin(ang) * 0.48
        ty = 0.66 + math.cos(ang) * 0.14
        b.sphere("white", 0.24, (tx, ty, 0.68), scale=(0.68, 1.25, 0.82), rot=(0.45, 0, -ang), segs=10, rings=7)
        b.sphere("star_glow", 0.14, (tx * 1.32, ty + 0.22, 0.9), segs=8, rings=6)
    b.add_cute_face(y_front=-0.49, z_eye=0.66, eye_sep=0.22, cheek_color="pink", nose_color="coral", nose_r=0.055)
    return b.finalize()


def build_pet_astralunicorn(mat, col):
    b = MeshBuilder("AstralUnicorn", mat, col)
    b.box("pearl", (1.02, 1.0, 0.94), (0, 0, 0.56), bevel=0.23, segs=3)
    # Pastel mane puffs
    for idx, (col_k, zz, yy) in enumerate([("rainbow_p", 1.04, -0.18), ("rainbow_b", 1.0, 0.06), ("rainbow_y", 0.88, 0.28), ("rainbow_g", 0.68, 0.44)]):
        b.sphere(col_k, 0.21, (0, yy, zz), scale=(0.95, 1.05, 0.88), segs=10, rings=7)
    # Golden unicorn horn
    b.cone("gold", r1=0.11, r2=0.01, depth=0.58, loc=(0, -0.28, 1.22), rot=(0.35, 0, 0), segs=8, smooth=True)
    # Ears
    for sx in (-1, 1):
        b.cone("pearl", r1=0.16, r2=0.02, depth=0.34, loc=(sx * 0.3, -0.06, 1.12), rot=(0.1, sx * 0.22, 0), segs=5, smooth=False)
        b.cone("rainbow_p", r1=0.09, r2=0.01, depth=0.22, loc=(sx * 0.3, -0.11, 1.09), rot=(0.1, sx * 0.22, 0), segs=5, smooth=False)
    # Angel wings
    for sx in (-1, 1):
        b.sphere("white", 0.34, (sx * 0.58, 0.08, 0.78), scale=(0.95, 0.42, 1.18), rot=(0.15, sx * -0.45, sx * 0.15), segs=10, rings=7)
        b.sphere("frost", 0.24, (sx * 0.74, 0.14, 0.92), scale=(0.9, 0.35, 0.78), rot=(0.15, sx * -0.58, sx * 0.15), segs=10, rings=7)
    # Gold hooves
    b.add_stubby_feet("gold", x_off=0.28, y_front=-0.22, y_back=0.24, z=0.1, rx=0.14, ry=0.18, rz=0.12)
    # Rainbow tail
    for col_k, ox, oz in [("rainbow_p", 0, 0.58), ("rainbow_b", 0.14, 0.48), ("lavender", -0.14, 0.48)]:
        b.sphere(col_k, 0.2, (ox, 0.62, oz), scale=(0.75, 1.25, 0.9), segs=10, rings=7)
    b.add_cute_face(y_front=-0.51, z_eye=0.66, eye_sep=0.22, cheek_color="rainbow_p", nose_color="blush", nose_r=0.05)
    return b.finalize()


# ---------------------------------------------------------------------------
# Eggs, Breakables, Props, Islands
# ---------------------------------------------------------------------------
def build_egg(name, base_col, accent_col, trim_col, style, mat, col):
    b = MeshBuilder(name, mat, col)
    # Egg shell (tapered ovoid)
    verts = b.sphere(base_col, radius=0.68, loc=(0, 0, 1.05), scale=(0.96, 0.96, 1.22), segs=18, rings=14)
    for v in verts:
        if v.co.z > 1.05:
            t = (v.co.z - 1.05) / 0.85
            s = max(0.58, 1.0 - 0.28 * t)
            v.co.x *= s
            v.co.y *= s
    # Pedestal ring base
    b.cyl("marble" if style == "cloud" else "rock" if style == "crystal" else "wood", 0.72, 0.22, (0, 0, 0.11), segs=14)
    b.cyl(trim_col, 0.58, 0.1, (0, 0, 0.27), segs=14)
    # Biome ornaments
    if style == "meadow":
        b.torus("grass", 0.64, 0.08, (0, 0, 0.62), segs=18, ring_segs=8)
        for i in range(6):
            a = 2 * math.pi * i / 6
            b.sphere(accent_col, 0.13, (math.cos(a) * 0.6, math.sin(a) * 0.6, 1.02 + (i % 2) * 0.26), segs=8, rings=6)
        b.cone("leaf", 0.16, 0.0, 0.4, (0.14, 0, 1.94), rot=(0, 0.4, 0), segs=5)
        b.cone("grass_light", 0.14, 0.0, 0.34, (-0.14, 0, 1.9), rot=(0, -0.45, 0), segs=5)
    elif style == "crystal":
        for i in range(5):
            a = 2 * math.pi * i / 5
            b.cone(accent_col, 0.18, 0.0, 0.62, (math.cos(a) * 0.56, math.sin(a) * 0.56, 0.98), rot=(-math.sin(a) * 0.52, math.cos(a) * 0.52, 0), segs=5, smooth=False)
        b.cone(trim_col, 0.2, 0.0, 0.68, (0, 0, 2.02), segs=6, smooth=False)
    else:
        for i in range(6):
            a = 2 * math.pi * i / 6
            b.sphere("white", 0.24, (math.cos(a) * 0.58, math.sin(a) * 0.58, 0.56), segs=10, rings=7)
        b.torus(trim_col, 0.72, 0.06, (0, 0, 1.56), rot=(0.24, 0, 0), segs=22, ring_segs=8)
        b.sphere("star_glow", 0.16, (0, 0, 2.02), segs=10, rings=7)
    return b.finalize()


def build_breakable_coinpile(mat, col):
    b = MeshBuilder("CoinPile", mat, col)
    b.cyl("dark_gold", 0.72, 0.12, (0, 0, 0.06), segs=14)
    offsets = [
        (0, 0, 0.18, 0.34), (-0.34, 0.12, 0.18, 0.28), (0.34, 0.1, 0.18, 0.28),
        (-0.18, -0.32, 0.18, 0.28), (0.2, -0.3, 0.18, 0.28), (0, 0.34, 0.18, 0.26),
        (-0.12, 0.06, 0.34, 0.28), (0.14, -0.04, 0.34, 0.28), (0, 0.02, 0.48, 0.26),
    ]
    for x, y, z, r in offsets:
        b.cyl("gold", r, 0.12, (x, y, z), segs=14)
    # Hero standing star coin
    b.cyl("yellow", 0.38, 0.11, (0, -0.04, 0.86), rot=(math.pi / 2, 0, 0.25), segs=16)
    b.sphere("star_glow", 0.14, (0, -0.1, 0.86), scale=(1.0, 0.4, 1.0), segs=8, rings=6)
    return b.finalize()


def build_breakable_gemcluster(mat, col):
    b = MeshBuilder("GemCluster", mat, col)
    b.cyl("deep_rock", 0.78, 0.24, (0, 0, 0.12), segs=9, smooth=False)
    gems = [
        ("cyan", 0.28, 1.24, (0, 0, 0.76), (0.05, 0.04, 0)),
        ("amethyst", 0.22, 0.96, (0.36, 0.12, 0.56), (0.2, -0.45, 0.2)),
        ("magenta", 0.2, 0.86, (-0.34, 0.18, 0.52), (0.18, 0.48, -0.1)),
        ("aqua", 0.18, 0.74, (0.12, -0.34, 0.46), (-0.48, -0.16, 0)),
        ("rose_quartz", 0.16, 0.64, (-0.22, -0.28, 0.4), (-0.42, 0.32, 0)),
    ]
    for ck, rad, h, loc, rot in gems:
        b.cone(ck, r1=rad, r2=0.02, depth=h, loc=loc, rot=rot, segs=6, smooth=False)
    return b.finalize()


def build_breakable_chest(mat, col):
    b = MeshBuilder("TreasureChest", mat, col)
    # Main wood box
    b.box("wood", (1.42, 0.98, 0.68), (0, 0, 0.36), bevel=0.05, segs=1, smooth=False)
    # Curved lid
    b.box("wood_light", (1.46, 1.02, 0.42), (0, 0, 0.86), bevel=0.14, segs=2)
    # Gold straps & clasp
    for sx in (-0.48, 0.48):
        b.box("gold", (0.16, 1.06, 0.72), (sx, 0, 0.36), bevel=0.02, segs=1, smooth=False)
        b.box("gold", (0.16, 1.08, 0.44), (sx, 0, 0.86), bevel=0.08, segs=1)
    b.box("dark_gold", (1.5, 1.08, 0.1), (0, 0, 0.68), bevel=0.02, segs=1, smooth=False)
    b.box("gold", (0.28, 0.16, 0.28), (0, -0.56, 0.66), bevel=0.03, segs=1, smooth=False)
    b.sphere("cyan", 0.1, (0, -0.62, 0.66), scale=(1.0, 0.5, 1.0), segs=8, rings=6)
    return b.finalize()


def build_prop_meadowtree(mat, col):
    b = MeshBuilder("MeadowTree", mat, col)
    b.cone("brown", 0.42, 0.26, 2.2, (0, 0, 1.1), segs=9, smooth=False)
    b.sphere("grass_dark", 1.18, (0, 0, 2.45), scale=(1.05, 1.05, 0.85), segs=10, rings=7, smooth=False)
    b.sphere("grass", 0.96, (0.42, -0.22, 2.9), scale=(0.95, 0.95, 0.82), segs=10, rings=7, smooth=False)
    b.sphere("grass_light", 0.88, (-0.34, 0.26, 3.18), scale=(0.95, 0.95, 0.78), segs=10, rings=7, smooth=False)
    return b.finalize()


def build_prop_flowerbush(mat, col):
    b = MeshBuilder("FlowerBush", mat, col)
    b.sphere("grass", 0.58, (0, 0, 0.34), scale=(1.2, 1.0, 0.78), segs=10, rings=6, smooth=False)
    b.sphere("grass_light", 0.42, (0.42, 0.12, 0.28), segs=9, rings=6, smooth=False)
    b.sphere("grass_dark", 0.38, (-0.42, -0.1, 0.26), segs=9, rings=6, smooth=False)
    for x, y, z, c in ((0.1, -0.44, 0.58, "pink"), (-0.28, -0.34, 0.48, "yellow"), (0.38, -0.24, 0.42, "white")):
        b.sphere(c, 0.14, (x, y, z), scale=(1.0, 1.0, 0.55), segs=8, rings=5)
    return b.finalize()


def build_prop_fence(mat, col):
    b = MeshBuilder("WoodenFence", mat, col)
    for sx in (-0.95, 0.95):
        b.box("wood", (0.22, 0.22, 1.15), (sx, 0, 0.57), bevel=0.03, segs=1, smooth=False)
    for sz in (0.38, 0.84):
        b.box("wood_light", (2.25, 0.14, 0.18), (0, 0, sz), bevel=0.02, segs=1, smooth=False)
    return b.finalize()


def build_prop_crystalspire(mat, col):
    b = MeshBuilder("CrystalSpire", mat, col)
    b.cyl("deep_rock", 0.72, 0.32, (0, 0, 0.16), segs=8, smooth=False)
    b.cone("amethyst", 0.44, 0.04, 2.8, (0, 0, 1.56), rot=(0.06, -0.04, 0), segs=6, smooth=False)
    b.cone("cyan", 0.32, 0.03, 1.9, (0.48, 0.14, 1.12), rot=(0.14, -0.38, 0), segs=6, smooth=False)
    b.cone("rose_quartz", 0.26, 0.02, 1.5, (-0.42, -0.22, 0.88), rot=(-0.2, 0.42, 0), segs=6, smooth=False)
    return b.finalize()


def build_prop_glowmushroom(mat, col):
    b = MeshBuilder("GlowMushroom", mat, col)
    b.cone("pearl", 0.24, 0.16, 1.05, (0, 0, 0.52), segs=10, smooth=True)
    b.sphere("cyan", 0.68, (0, 0, 1.08), scale=(1.1, 1.1, 0.56), segs=12, rings=8)
    for x, y, z in ((0.28, -0.32, 1.24), (-0.28, -0.24, 1.26), (0.04, 0.26, 1.32)):
        b.sphere("star_glow", 0.11, (x, y, z), scale=(1.0, 1.0, 0.4), segs=8, rings=5)
    return b.finalize()


def build_prop_cloudpuff(mat, col):
    b = MeshBuilder("CloudPuff", mat, col)
    for x, y, z, r in ((0, 0, 0.52, 0.72), (-0.68, 0.04, 0.38, 0.52), (0.68, -0.04, 0.4, 0.54), (0.28, 0.3, 0.56, 0.44)):
        b.sphere("cloud", r, (x, y, z), scale=(1.15, 0.95, 0.76), segs=10, rings=7)
    return b.finalize()


def build_prop_skyarch(mat, col):
    b = MeshBuilder("SkyArch", mat, col)
    for sx in (-1.65, 1.65):
        b.box("marble", (0.58, 0.58, 3.2), (sx, 0, 1.6), bevel=0.06, segs=1, smooth=False)
        b.box("gold", (0.72, 0.72, 0.22), (sx, 0, 0.11), bevel=0.04, segs=1, smooth=False)
        b.box("gold", (0.72, 0.72, 0.22), (sx, 0, 3.16), bevel=0.04, segs=1, smooth=False)
    b.box("marble", (4.05, 0.62, 0.58), (0, 0, 3.55), bevel=0.08, segs=1, smooth=False)
    b.box("gold", (4.22, 0.72, 0.16), (0, 0, 3.88), bevel=0.03, segs=1, smooth=False)
    b.cone("star_glow", 0.28, 0.0, 0.44, (0, 0, 4.46), segs=4, smooth=False)
    b.cone("star_glow", 0.28, 0.0, 0.44, (0, 0, 4.02), rot=(math.pi, 0, 0), segs=4, smooth=False)
    return b.finalize()


def build_prop_starpillar(mat, col):
    b = MeshBuilder("StarPillar", mat, col)
    b.box("marble", (0.78, 0.78, 0.28), (0, 0, 0.14), bevel=0.04, segs=1, smooth=False)
    b.cyl("cloud", 0.28, 2.2, (0, 0, 1.32), segs=12, smooth=True)
    b.box("gold", (0.72, 0.72, 0.2), (0, 0, 2.48), bevel=0.03, segs=1, smooth=False)
    b.cone("star_glow", 0.3, 0.0, 0.48, (0, 0, 3.28), segs=4, smooth=False)
    b.cone("star_glow", 0.3, 0.0, 0.48, (0, 0, 2.8), rot=(math.pi, 0, 0), segs=4, smooth=False)
    return b.finalize()


def build_floating_island(name, top_col, mid_col, bot_col, radius, mat, col):
    b = MeshBuilder(name, mat, col)
    # Flat-top gameplay deck + tapered faceted low-poly island underside
    b.cyl(top_col, radius, 0.85, (0, 0, -0.42), segs=12, smooth=False)
    b.cone(mid_col, radius * 0.94, radius * 0.58, 2.4, (0, 0, -2.02), segs=10, smooth=False)
    b.cone(bot_col, radius * 0.58, 0.35, 3.2, (0, 0, -4.8), segs=9, smooth=False)
    return b.finalize(ground=False)


# ---------------------------------------------------------------------------
# Preview Renderers (clean studio lighting with transparent/sky background)
# ---------------------------------------------------------------------------
def configure_render(res_x=1600, res_y=1000):
    scene = bpy.context.scene
    # Pick best fast engine safely across Blender 4.x / 5.x
    engines = [item.identifier for item in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
    if "BLENDER_EEVEE_NEXT" in engines:
        scene.render.engine = "BLENDER_EEVEE_NEXT"
    elif "BLENDER_EEVEE" in engines:
        scene.render.engine = "BLENDER_EEVEE"
    else:
        scene.render.engine = "BLENDER_WORKBENCH"

    scene.render.resolution_x = res_x
    scene.render.resolution_y = res_y
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = 'PNG'
    try:
        scene.view_settings.view_transform = 'Standard'
    except Exception:
        pass
    if scene.render.engine == "BLENDER_WORKBENCH":
        scene.display.shading.light = 'STUDIO'
        scene.display.shading.color_type = 'TEXTURE'
        scene.display.shading.show_shadows = True
        scene.display.shading.show_cavity = True

    world = bpy.data.worlds.new("SkyWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.72, 0.86, 0.99, 1.0)
        bg.inputs["Strength"].default_value = 0.9

    # Studio lights
    sun_data = bpy.data.lights.new("Sun", type='SUN')
    sun_data.energy = 3.0
    sun = bpy.data.objects.new("Sun", sun_data)
    sun.rotation_euler = (math.radians(48), math.radians(18), math.radians(-32))
    scene.collection.objects.link(sun)

    fill_data = bpy.data.lights.new("Fill", type='SUN')
    fill_data.energy = 1.1
    fill_data.color = (0.82, 0.92, 1.0)
    fill = bpy.data.objects.new("Fill", fill_data)
    fill.rotation_euler = (math.radians(65), 0, math.radians(145))
    scene.collection.objects.link(fill)


def render_grid_preview(objs, filepath, cols=5, spacing=2.3, cam_dist=11.5, cam_z=5.6, target_z=0.65, res_x=1600, res_y=1000):
    scene = bpy.context.scene
    scene.render.resolution_x = res_x
    scene.render.resolution_y = res_y

    # Save original positions and hide non-target objects
    saved = {}
    target_set = set(objs)
    for o in bpy.data.objects:
        if o.type == 'MESH':
            saved[o.name] = (o.location.copy(), o.rotation_euler.copy(), o.hide_render)
            o.hide_render = o not in target_set

    rows = math.ceil(len(objs) / cols)
    for idx, o in enumerate(objs):
        r = idx // cols
        c = idx % cols
        x = (c - (cols - 1) / 2.0) * spacing
        y = (r - (rows - 1) / 2.0) * spacing * 1.18
        # Slight vertical step per row so back rows stay 100% visible!
        z_lift = r * 0.55 if rows > 1 else 0.0
        o.location = Vector((x, y, z_lift))
        o.rotation_euler = Euler((0, 0, math.radians(-18)), 'XYZ')

    # Add temporary ground plane for grounding shadows
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=24)
    gmesh = bpy.data.meshes.new("_PreviewGround")
    bm.to_mesh(gmesh)
    bm.free()
    gmat = bpy.data.materials.new("_PreviewGroundMat")
    gmat.use_nodes = True
    bsdf = gmat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (0.88, 0.94, 0.98, 1.0)
        bsdf.inputs["Roughness"].default_value = 0.85
    gmesh.materials.append(gmat)
    ground = bpy.data.objects.new("_PreviewGround", gmesh)
    ground.location = Vector((0, 0, -0.01))
    scene.collection.objects.link(ground)

    cam_data = bpy.data.cameras.new("_PreviewCam")
    cam_data.lens = 35
    cam = bpy.data.objects.new("_PreviewCam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = Vector((0, -cam_dist, cam_z))
    direction = Vector((0, 0.2, target_z)) - cam.location
    cam.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()
    scene.camera = cam

    scene.render.filepath = filepath
    bpy.ops.render.render(write_still=True)

    # Cleanup
    bpy.data.objects.remove(cam, do_unlink=True)
    bpy.data.cameras.remove(cam_data, do_unlink=True)
    bpy.data.objects.remove(ground, do_unlink=True)
    bpy.data.meshes.remove(gmesh, do_unlink=True)
    bpy.data.materials.remove(gmat, do_unlink=True)

    for o in bpy.data.objects:
        if o.name in saved:
            loc, rot, hid = saved[o.name]
            o.location = loc
            o.rotation_euler = rot
            o.hide_render = hid


def export_fbx(obj, out_path):
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.export_scene.fbx(
        filepath=out_path,
        use_selection=True,
        global_scale=1.0,
        apply_unit_scale=True,
        apply_scale_options='FBX_SCALE_ALL',
        axis_forward='-Z',
        axis_up='Y',
        object_types={'MESH'},
        use_mesh_modifiers=True,
        mesh_smooth_type='FACE',
        path_mode='COPY',
        embed_textures=True,
        bake_anim=False,
    )


def main():
    print("[SkyPaws] Generating color palette atlas...")
    generate_palette_png(TEX_PATH)

    reset_scene()
    mat = make_palette_material(TEX_PATH)

    col_pets = get_collection("Pets")
    col_eggs = get_collection("Eggs")
    col_break = get_collection("Breakables")
    col_props = get_collection("Props")
    col_islands = get_collection("Islands")

    print("[SkyPaws] Building 15 pets...")
    pet_builders = [
        build_pet_sunpup, build_pet_bramblebun, build_pet_clovercat, build_pet_dewyfox, build_pet_gildedbee,
        build_pet_geomole, build_pet_prismfrog, build_pet_quartzbat, build_pet_amethystowl, build_pet_opaldragon,
        build_pet_fluffsheep, build_pet_breezebird, build_pet_haloseal, build_pet_cometkitsune, build_pet_astralunicorn,
    ]
    pets = [fn(mat, col_pets) for fn in pet_builders]

    print("[SkyPaws] Building eggs, breakables, props, and islands...")
    eggs = [
        build_egg("MeadowEgg", "cream", "yellow", "gold", "meadow", mat, col_eggs),
        build_egg("CrystalEgg", "indigo", "cyan", "amethyst", "crystal", mat, col_eggs),
        build_egg("CloudEgg", "cloud", "sky_light", "gold", "cloud", mat, col_eggs),
    ]
    breakables = [
        build_breakable_coinpile(mat, col_break),
        build_breakable_gemcluster(mat, col_break),
        build_breakable_chest(mat, col_break),
    ]
    props = [
        build_prop_meadowtree(mat, col_props),
        build_prop_flowerbush(mat, col_props),
        build_prop_fence(mat, col_props),
        build_prop_crystalspire(mat, col_props),
        build_prop_glowmushroom(mat, col_props),
        build_prop_cloudpuff(mat, col_props),
        build_prop_skyarch(mat, col_props),
        build_prop_starpillar(mat, col_props),
    ]
    islands = [
        build_floating_island("IslandMeadow", "grass", "dirt", "dirt_dark", 6.5, mat, col_islands),
        build_floating_island("IslandCrystal", "deep_rock", "slate", "dark_slate", 6.5, mat, col_islands),
        build_floating_island("IslandCloud", "cloud", "cloud_shade", "periwinkle", 6.5, mat, col_islands),
    ]

    # Export every mesh as its own FBX
    for o in pets:
        export_fbx(o, os.path.join(EXPORT_DIR, "pets", f"{o.name}.fbx"))
    for o in eggs:
        export_fbx(o, os.path.join(EXPORT_DIR, "eggs", f"{o.name}.fbx"))
    for o in breakables:
        export_fbx(o, os.path.join(EXPORT_DIR, "breakables", f"{o.name}.fbx"))
    for o in props:
        export_fbx(o, os.path.join(EXPORT_DIR, "props", f"{o.name}.fbx"))
    for o in islands:
        export_fbx(o, os.path.join(EXPORT_DIR, "islands", f"{o.name}.fbx"))

    # Arrange showcase neatly in .blend file
    for i, o in enumerate(pets):
        o.location = Vector(((i % 5 - 2) * 2.4, -(i // 5) * 2.5, 0))
    for i, o in enumerate(eggs):
        o.location = Vector(((i - 1) * 3.0, 4.0, 0))
    for i, o in enumerate(breakables):
        o.location = Vector(((i - 1) * 3.0, 7.0, 0))
    for i, o in enumerate(props):
        o.location = Vector(((i % 4 - 1.5) * 4.2, 11.0 + (i // 4) * 4.5, 0))
    for i, o in enumerate(islands):
        o.location = Vector(((i - 1) * 16.0, 24.0, 0))

    configure_render()
    print("[SkyPaws] Rendering preview contact sheets...")
    render_grid_preview(
        pets,
        os.path.join(PREVIEW_DIR, "pets_preview.png"),
        cols=5, spacing=2.65, cam_dist=14.2, cam_z=6.6, target_z=1.1, res_x=1600, res_y=1000
    )
    render_grid_preview(
        eggs + breakables,
        os.path.join(PREVIEW_DIR, "eggs_breakables_preview.png"),
        cols=3, spacing=3.3, cam_dist=11.6, cam_z=5.6, target_z=1.1, res_x=1400, res_y=920
    )
    render_grid_preview(
        props,
        os.path.join(PREVIEW_DIR, "props_preview.png"),
        cols=4, spacing=4.6, cam_dist=19.8, cam_z=8.6, target_z=1.9, res_x=1600, res_y=960
    )

    bpy.ops.wm.save_as_mainfile(filepath=BLEND_OUT)
    print(f"[SkyPaws] Done! Exported {len(pets)+len(eggs)+len(breakables)+len(props)+len(islands)} FBX assets & saved {BLEND_OUT}")


if __name__ == "__main__":
    main()
