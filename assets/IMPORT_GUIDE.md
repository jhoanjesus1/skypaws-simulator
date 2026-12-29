# SkyPaws: Toss & Tame — Studio & Blender Guide

Updated with the **Throw-to-Tame** Launch Lane gameplay loop, **glossy white-card cartoon UI**, **escalating 3-minute Playtime Gifts**, and **41 exported Blender `.fbx` models**!

## 1. Play Right Now
Open directly in **Roblox Studio** and press **Play**:
- `c:\Users\Johan Romero\Downloads\video engine\skypaws-simulator\SkyPawsSimulator.rbxl`

Or live-sync with Rojo 7.8.1:
```powershell
& "c:\Users\Johan Romero\Downloads\video engine\skypaws-simulator\tools\rojo\rojo.exe" serve "c:\Users\Johan Romero\Downloads\video engine\skypaws-simulator\default.project.json"
```
Then in Roblox Studio: **Plugins → Rojo → Connect**.

## 2. Blender 3D Assets (41 FBX Files)
- **Pets (15)**: `assets/exports/pets/*.fbx` → import to `ReplicatedStorage.Assets.Pets`
- **Toy Lures & Power Pad (9)**: `assets/exports/lures/*.fbx` → import to `ReplicatedStorage.Assets.Lures`
- **Eggs (3)**, **Breakables (3)**, **Props (8)**, **Islands (3)** → matching folders under `ReplicatedStorage.Assets`
- Open `blender/skypaws_assets.blend` or `blender/skypaws_lures.blend` in Blender 5.3 to edit models.
- Single palette texture: `assets/exports/textures/skypaws_palette.png`.

`src/shared/ModelBuilder.luau` automatically swaps in any imported Blender mesh with the same name (`SunPup`, `AcornBall`, `HoneyDisc`, etc.)!

## 3. Controls & Gameplay Loop
- **`E`** or **`💪 TRAIN`** (or **`AUTO TRAIN ON`**) — Build Launch Power on the Crystal Power Pad!
- **`SPACE`** or **`🚀 LAUNCH!`** (or **`AUTO LAUNCH ON`**) — Stop the **0–20 Launch Meter** on **`19–20`** for a **PERFECT LAUNCH!** (`+35%` distance & `+25%` luck!).
- **Sweet Spot Depth Luck** — Landing in the glowing **back third** of any biome massively boosts Rare / Epic / Legendary / Mythic & Golden / Shiny / Rainbow pulls!
- **Sanctuary Pen** — Caught pets hop around inside your fenced pen earning passive **`$/sec`**!
- **3-Minute Escalating Playtime Gifts** — Click **`GIFT IN MM:SS`** on the right; every 3 minutes unlocks a strictly bigger reward (Tier 1 → Tier 12+ **Endless Vault**!).
- **Promo Codes (`ABX`)** — Try: `RELEASE`, `SKYPAWS`, `LUCKY`, `RAINBOW`.
- **Hotkeys**: `P` Pets/Fuse/Index • `R` Rebirth • `G` 3-Min Gifts • `L` Toy Lures • `T` Sky Trails
