# Everfall · G'wizard Defense

A 3D high-fantasy medieval tower defense game where terrain height, path width, seasons, weather, towers, and enemy variety shape the defense.

![Spring in Everfall, with the road winding from the red gate to the blue keep](docs/screenshots/valley.png)

| Title screen | Autumn defenses |
| --- | --- |
| ![Illustrated Everfall title screen and map seed controls](docs/screenshots/menu.png) | ![Five towers guarding the road in autumn mist](docs/screenshots/autumn.png) |
| **Winter siege** | **The Gkniant** |
| ![Snow covering the valley during wave eight](docs/screenshots/snow.png) | ![The crowned Gkniant leading raiders past a Frost Spire](docs/screenshots/battle.png) |

<details>
<summary>Compare with the original prototype on the same seed</summary>

![The original terrain, road and HUD on seed 20260522](docs/screenshots/before.png)

</details>

See `DESIGN.md` for the current design brief, `CHANGELOG.md` for project history, and `REFERENCE.md` for a file/function map.

## Game

Run the main scene in Godot 4.6 and choose **Begin siege**. Leave the map seed blank to explore a new valley or enter `20260522` for the regression map. The red gate sends raiders toward the blue keep. Start with two G'wizards on bends where their highlighted arcs cover several stretches of road.

| Input | Action |
| --- | --- |
| 1, 2, 3 | Pick a tower slot, then left-click a valid site |
| Space | Start the next wave |
| F | Aim Frost Nova, then click a group. A miss preserves the charge |
| Left click | Inspect a tower or clear the current selection |
| T / U | Cycle target priority / upgrade the selected tower |
| Esc | Cancel aiming or building, pause, or resume |
| Right drag / middle drag | Orbit and tilt / pan |
| Wheel / WASD / arrows | Zoom / move |

### Surviving the siege

- The forecast applies to the wave shown in the HUD. Spring is calm, summer speeds enemies up, autumn mist reduces range and winter snow slows enemies. Each season lasts two waves.
- Narrow road segments slow traffic by 25%. High sites improve damage and range. Hover the red gate to scout the enemy mix.
- Each wave grants one Frost Nova. Chilled targets take 60% more direct damage from non-frost towers. The Gkniant resists strong slows.
- Draft XP rewards while fighting. At level three, G'wizards chain bolts, Longbows execute weakened enemies, Frost Spires chill groups and Rune Mortars widen their blasts.
- A flawless defense earns 14 gold and 100 points. On wave eight, the crowned Gkniant costs ten lives if it reaches the keep. Win to unlock endless waves for that run.
- Best scores save locally in `user://everfall.cfg` at wave clear or defeat. The sound toggle lasts for the session.

The game is split into small Godot scenes:

- `scenes/main.tscn` coordinates the round and tower placement.
- `scenes/level_map.tscn` owns the seeded terrain, path, camera and valley scenery.
- `scenes/tower.tscn` owns the tower asset and attacks.
- `scenes/enemy.tscn` owns the enemy asset, movement, and health.
- `scenes/hud.tscn` owns the container-based HUD and build/start-wave UI.
- `assets/ui/icons/` contains the UI icons. The title and pause screens share the original illustration in `assets/ui/everfall.png`.

Game balance lives in `scripts/game_balance.gd`, but gameplay scripts consume typed definitions from `scripts/tower_definition.gd`, `scripts/enemy_definition.gd`, `scripts/wave_definition.gd`, and `scripts/reward_definition.gd`. Run progress lives in `scripts/run_state.gd`; HUD updates flow through `scripts/hud_view_model.gd`; terrain/build queries use small typed result objects instead of ad hoc dictionaries.

Camera behavior lives in `scripts/camera_controller.gd`. UI styling lives in `scripts/ui_theme.gd`; shared 3D material helpers live in `scripts/materials.gd`.

## Development

Codex project guidance lives in `AGENTS.md`.
Meaningful changes should be recorded in `CHANGELOG.md`.

Architecture rule of thumb: keep `main.gd` as the scene coordinator, keep balance numbers in `game_balance.gd`, keep mutable run values in `run_state.gd`, and prefer typed payload objects over long parameter lists or cross-script dictionaries.
Treat gameplay state as the simulation core and HUD code as a presentation/input client. Godot scene-tree work should stay on the main thread unless a system is deliberately designed around thread-safe data handoff.

Version tags use date-based names: `YYYY-MM-DD.N`, incrementing `N` for each tag created on the same date.

### Godot Command Setup

Use the setup script whenever installing or switching Godot versions:

```powershell
./tools/set-godot.ps1 -GodotPath "C:\Path\To\Godot.exe"
```

It stores the executable path in the user-level `GODOT_EXE` environment variable, writes a stable `godot.cmd` shim to `~/bin`, and makes sure `~/bin` is on the user `Path`. After that, new terminals can use:

```powershell
godot --version
```

Run a basic Godot project validation with:

```powershell
./tools/validate-godot.ps1
```

If Godot is not on `PATH`, pass the executable path:

```powershell
./tools/validate-godot.ps1 -GodotPath "C:\Path\To\Godot.exe"
```

For combat-loop changes, run the short headless smoke:

```powershell
./tools/validate-godot.ps1 -RunSmoke
```

Run the full siege smoke with the normal economy, boss, endless transition, restart and defeat checks with `./tools/validate-godot.ps1 -RunSiege`. Headless tests skip score writes. The validator prefers the Windows console executable and treats warnings, errors and missing logs as failures.

To inspect the exact commands without launching Godot, add `-ShowCommandOnly`.
