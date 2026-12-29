# SkyPaws Simulator (`Hero Eggs: Toss & Assemble`)

A modular **Roblox Luau + Rojo** simulator game featuring a Throw-to-Tame Launch Lane loop, gym workout progression, collectible hero squads with mutations/fusing, escalating playtime gifts, custom Blender 3D assets, and headless **Lune** economy checks.

> **Naming note:** The repository folder and Rojo project (`default.project.json`) are named `SkyPawsSimulator`, while the in-game title configured in [`src/shared/Config.luau`](src/shared/Config.luau) is **Hero Eggs: Toss & Assemble**. The original asset guide is preserved in [`assets/IMPORT_GUIDE.md`](assets/IMPORT_GUIDE.md).

## Features

- **Core Throw-to-Tame Loop:** Train Launch Power at your plot's Pull-Up Bar or Push-Up Mat, step onto the Egg Launch Pad, and time the `0–20` Launch Meter (`19+` for `PERFECT!`).
- **5 Launch Lane Biomes** (`src/shared/Zones.luau`): `Midtown City`, `Avengers HQ`, `Wakanda Ridge`, `Asgard Bifrost`, and `Cosmic Summit` (0–980m+).
- **17 Collectible Heroes** (`src/shared/Pets.luau`): Common through Mythic plus **2 Secret** heroes, with 4 fusion/mutation tiers (`Normal` / Classic, `Golden` / Gold Armor, `Shiny` / Cosmic, `Rainbow` / Infinity).
- **8 Throwable Eggs & 6 Trails** (`src/shared/Lures.luau`, `src/shared/Trails.luau`): Distance, luck, coin, power, and speed upgrades.
- **8 Player Plots:** Hero HQ bases with up to 12 display pedestals, gym upgrade tiers, leaderstats, and DataStore persistence (`SchemaVersion = 3`).
- **Live Events & Retention Systems:**
  - Server-wide **Doomsday Surge** (`60s` active every `240s`)
  - Escalating **3-minute Playtime Gifts** (12 handcrafted tiers + endless scaling)
  - 7-day daily rewards, Index milestones, Rebirth ranks, and promo codes (`AVENGERS`, `HEROES`, `STARK`, `WAKANDA`, `INFINITY`, `RELEASE`, `SKYPAWS`)
- **4-Step Onboarding Tutorial:** Interactive tutorial with a 3D guiding beam.
- **Blender Asset Pipeline:** `.blend` source scenes, Python generator scripts, exported `.fbx` models, palette texture, and preview renders.
- **Strict Luau & Headless Verification:** Every source file uses `--!strict`, passing `luau-lsp`, `selene`, `stylua`, `rojo build`, and `lune`.

## Project Structure

```text
skypaws-simulator/
├── default.project.json       # Rojo DataModel mapping
├── SkyPawsSimulator.rbxl      # Prebuilt Roblox Studio place file
├── src/
│   ├── HUDConfig.luau         # Main HUD configuration
│   ├── shared/                # Config, Types, Remotes, Format, Pets, Zones, Lures, Trails, Gifts, ModelBuilder
│   ├── server/                # Main, DataService, GameService, WorldService
│   └── client/                # Main, UIController, UITheme, LaunchVisualController, SoundController, MainHUDBridge
├── assets/
│   ├── IMPORT_GUIDE.md        # Studio & Blender import guide
│   ├── exports/               # Exported FBX meshes & palette texture
│   ├── previews/              # Rendered asset previews
│   └── ui/                    # MainHUD.rbxmx & extracted UI controllers
├── blender/                   # Blender source scenes (.blend) & Python builders
├── tests/
│   └── economy.test.luau      # Headless Lune economy & invariant tests
├── .gitignore
├── LICENSE                    # MIT License
└── README.md
```

## Quick Start

### Option 1 — Open Directly in Roblox Studio
1. Open `SkyPawsSimulator.rbxl` in **Roblox Studio**.
2. Press **Play**.

### Option 2 — Live Sync with Rojo
Install [Rojo](https://rojo.space/) (v7.x), then run:

```powershell
rojo serve default.project.json
```

In Roblox Studio, open **Plugins → Rojo → Connect**.

### Option 3 — Build a `.rbxl` File
```powershell
rojo build default.project.json -o SkyPawsSimulator.rbxl
```

> **Note:** `tools/rojo/` is excluded via `.gitignore` so executables are not committed to Git.

## Controls & Hotkeys

| Input | Action |
| --- | --- |
| `E` | Train at your gym station (Pull-Up / Push-Up) or open the Launcher when on the Launch Pad |
| `Space` | Launch the equipped Hero Egg while the Launcher is open |
| `P` | Open Heroes / Fuse / Index panel |
| `R` | Open Rebirth panel |
| `L` | Open Eggs (`Lures`) panel |
| `T` | Open Trails panel |
| `Esc` | Close Launcher (and pause Auto Launch) |

## Verification & Testing

Run the headless economy checks with [Lune](https://lune-org.github.io/docs/):

```powershell
lune run tests/economy.test.luau
```

Optional static checks (matching the repo's `--!strict` standard):

```powershell
rojo sourcemap default.project.json -o sourcemap.json
luau-lsp analyze --sourcemap=sourcemap.json src/
selene src/
stylua --check src/ tests/
rojo build default.project.json -o test-build.rbxl
```

Verified locally:
- `rojo sourcemap` — PASS
- `luau-lsp analyze` — PASS
- `selene` — `0 errors, 0 warnings, 0 parse errors`
- `stylua --check` — PASS
- `rojo build` — Built cleanly (`194.8 KB`)
- `lune run tests/economy.test.luau` — `ALL SKYPAWS ECONOMY CHECKS PASSED!`

## Contributing

1. Fork this repository and create a feature branch (`git checkout -b feat/my-change`).
2. Keep Luau scripts `--!strict` and formatted with StyLua.
3. Run `lune run tests/economy.test.luau`, `selene src/`, and `rojo build` before opening a Pull Request.
4. Keep unrelated generated files (`tools/`, `*.blend1`, `__pycache__/`, temp `.rbxl` builds) out of commits.

## License

Code authored for this repository is licensed under the [MIT License](LICENSE). Note that several hero and biome names in `src/shared/` are inspired by comic-book superhero characters — if you publish a commercial fork on Roblox, replace those names/branding with original IP.
