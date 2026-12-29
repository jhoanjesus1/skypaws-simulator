"""
SkyPaws: Toss & Tame - Blender 5.3 Generator for Toy Lures & Crystal Power Pad
Reuses the existing skypaws_palette.png atlas and exports FBX files to assets/exports/lures/.
"""

import math
import os
import sys
import bpy
from mathutils import Vector, Euler

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, SCRIPT_DIR)
import build_assets as ba

LURE_EXPORT = os.path.join(ba.EXPORT_DIR, "lures")
os.makedirs(LURE_EXPORT, exist_ok=True)


def build_acorn_ball(mat, col):
    b = ba.MeshBuilder("AcornBall", mat, col)
    b.sphere("wood_light", 0.56, (0, 0, 0.58), segs=14, rings=10)
    b.sphere("brown", 0.58, (0, 0, 0.88), scale=(1.04, 1.04, 0.45), segs=14, rings=8)
    b.cyl("dark_brown", 0.08, 0.28, (0, 0, 1.18), segs=8)
    b.torus("clover", 0.56, 0.07, (0, 0, 0.68), segs=16, ring_segs=6)
    return b.finalize()


def build_feather_dart(mat, col):
    b = ba.MeshBuilder("FeatherDart", mat, col)
    b.cyl("sky", 0.14, 1.35, (0, 0, 0.72), rot=(math.pi / 2, 0, 0), segs=10)
    b.cone("gold", 0.22, 0.0, 0.48, (0, -0.84, 0.72), rot=(-math.pi / 2, 0, 0), segs=8)
    for ang in (0, 2 * math.pi / 3, 4 * math.pi / 3):
        b.box("white", (0.58, 0.36, 0.07), (math.cos(ang) * 0.28, 0.58, 0.72 + math.sin(ang) * 0.28), rot=(0, ang, 0), bevel=0.02, segs=1)
    return b.finalize()


def build_honey_disc(mat, col):
    b = ba.MeshBuilder("HoneyDisc", mat, col)
    b.cyl("gold", 0.78, 0.2, (0, 0, 0.35), segs=18)
    b.torus("amber", 0.72, 0.09, (0, 0, 0.38), segs=20, ring_segs=8)
    b.sphere("lemon", 0.32, (0, 0, 0.46), scale=(1.0, 1.0, 0.55), segs=12, rings=7)
    return b.finalize()


def build_prism_orb(mat, col):
    b = ba.MeshBuilder("PrismOrb", mat, col)
    b.sphere("cyan", 0.56, (0, 0, 0.68), segs=14, rings=10)
    b.torus("amethyst", 0.74, 0.07, (0, 0, 0.68), rot=(0.55, 0.25, 0), segs=22, ring_segs=8)
    b.torus("rose_quartz", 0.74, 0.06, (0, 0, 0.68), rot=(-0.55, -0.35, 0), segs=22, ring_segs=8)
    return b.finalize()


def build_cloud_kite(mat, col):
    b = ba.MeshBuilder("CloudKite", mat, col)
    b.box("cloud", (0.98, 0.98, 0.14), (0, 0, 0.85), rot=(0.3, 0, math.pi / 4), bevel=0.04, segs=1)
    b.box("pink", (1.28, 0.12, 0.18), (0, 0, 0.85), rot=(0.3, 0, 0), bevel=0.02, segs=1)
    b.box("sky", (0.12, 1.28, 0.18), (0, 0, 0.85), rot=(0.3, 0, 0), bevel=0.02, segs=1)
    b.sphere("yellow", 0.16, (0, 0.68, 0.56), segs=8, rings=6)
    return b.finalize()


def build_storm_rang(mat, col):
    b = ba.MeshBuilder("ThunderBoomerang", mat, col)
    b.box("blue", (0.95, 0.28, 0.16), (-0.36, -0.22, 0.55), rot=(0, 0, 0.48), bevel=0.05, segs=2)
    b.box("blue", (0.95, 0.28, 0.16), (0.36, -0.22, 0.55), rot=(0, 0, -0.48), bevel=0.05, segs=2)
    b.sphere("yellow", 0.18, (-0.72, -0.44, 0.56), segs=8, rings=6)
    b.sphere("yellow", 0.18, (0.72, -0.44, 0.56), segs=8, rings=6)
    b.cone("cyan", 0.16, 0.0, 0.36, (0, 0.05, 0.72), segs=5)
    return b.finalize()


def build_comet_disc(mat, col):
    b = ba.MeshBuilder("CometFrisbee", mat, col)
    b.cyl("coral", 0.8, 0.2, (0, 0, 0.38), segs=18)
    b.torus("star_glow", 0.74, 0.08, (0, 0, 0.42), segs=20, ring_segs=8)
    b.cone("gold", 0.24, 0.0, 0.5, (0, 0, 0.66), segs=5)
    return b.finalize()


def build_astral_orb(mat, col):
    b = ba.MeshBuilder("AstralLantern", mat, col)
    b.sphere("rainbow_p", 0.58, (0, 0, 0.74), segs=16, rings=12)
    b.torus("gold", 0.78, 0.08, (0, 0, 0.74), rot=(0.2, 0, 0), segs=24, ring_segs=8)
    b.torus("cyan", 0.72, 0.06, (0, 0, 0.74), rot=(-0.65, 0.4, 0), segs=22, ring_segs=8)
    b.cone("star_glow", 0.22, 0.0, 0.44, (0, 0, 1.48), segs=4)
    return b.finalize()


def build_power_pad(mat, col):
    b = ba.MeshBuilder("CrystalPowerPad", mat, col)
    b.cyl("marble", 1.35, 0.26, (0, 0, 0.13), segs=16)
    b.torus("cyan", 1.24, 0.1, (0, 0, 0.28), segs=22, ring_segs=8)
    b.cyl("amethyst", 0.92, 0.16, (0, 0, 0.32), segs=16)
    b.cone("star_glow", 0.28, 0.0, 0.68, (0, 0, 0.95), segs=4)
    return b.finalize()


def main():
    ba.generate_palette_png(ba.TEX_PATH)
    ba.reset_scene()
    mat = ba.make_palette_material(ba.TEX_PATH)
    col = ba.get_collection("Lures")

    builders = [
        build_acorn_ball, build_feather_dart, build_honey_disc, build_prism_orb,
        build_cloud_kite, build_storm_rang, build_comet_disc, build_astral_orb,
        build_power_pad,
    ]
    objs = [fn(mat, col) for fn in builders]
    for o in objs:
        ba.export_fbx(o, os.path.join(LURE_EXPORT, f"{o.name}.fbx"))

    ba.configure_render()
    ba.render_grid_preview(
        objs,
        os.path.join(ba.PREVIEW_DIR, "lures_preview.png"),
        cols=3, spacing=2.9, cam_dist=11.4, cam_z=5.6, target_z=0.9, res_x=1400, res_y=920
    )
    blend_path = os.path.join(ba.ROOT_DIR, "blender", "skypaws_lures.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend_path)
    print(f"[SkyPaws] Exported {len(objs)} Toy Lure & Pad FBX assets!")


if __name__ == "__main__":
    main()
