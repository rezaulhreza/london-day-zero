# London: Day Zero

A first-person zombie survival game set in London, 14 days after the outbreak. Built with Godot 4.7.2 and tested on an Apple M2 Mac, with full DualSense support.

One evacuation flight leaves Westminster Bridge at 05:40. You wake up in a flat on Marsh Lane at 02:51.

## Play

1. Download the app from the Releases page, or build it (see below).
2. Move `London Day Zero.app` to `/Applications`.
3. Open the app. If macOS blocks it, right-click the app and choose Open.

A DualSense or another controller is recommended. Connect it by Bluetooth or USB before or during play. On-screen prompts change to match the device you use.

## Modes

- **Story**: five missions, from the flat to the bridge. The ending depends on who is still with you and on the choices you make.
- **Hardcore story**: infected hit harder, and one death deletes the save.
- **Endless survival**: scavenge by day and survive each night.
- **Horde**: hold the Lamplighter pub against waves.
- **Free exploration**: walk through the map with few infected.

## Controls

| Action | DualSense | Keyboard and mouse |
| --- | --- | --- |
| Move, look | Left stick, right stick | W A S D, mouse |
| Sprint | L3 | Shift |
| Push away | R3 | V |
| Aim or block | L2 | Right mouse button |
| Attack or fire (hold for a heavy swing) | R2 | Left mouse button |
| Dodge | L1 | Alt |
| Quick equipment | R1 | G |
| Jump, vault, climb | Cross | Space |
| Crouch | Circle | C or Ctrl |
| Use, search, reload | Square | E, R |
| Next weapon | Triangle | Tab |
| Torch, quick heal | D-pad up, down | F, H |
| Previous, next item | D-pad left, right | Z, X or mouse wheel |
| Bag and map | Touchpad | I |
| Lean | Crouch, hold L2, left stick | Q, T |
| Pause | Options | Esc |

## Settings

Picture quality, render scale, frame limit, infected population, gore, field of view, film grain, look sensitivity, stick dead zone, aim assist, vibration, subtitles and volume.

## Build

Requirements: Godot 4.7.2 with the macOS export templates.

```bash
godot --headless --path . --import
```

```bash
mkdir -p build && godot --headless --path . --export-release "macOS" "build/London Day Zero.app"
```

## Tests

The tests drive the real game. They need no other tools.

Whole app (menus, saves, death, every mode, every ending):

```bash
godot --headless --path . -- --test --smoke
```

One mission with an automated player:

```bash
godot --headless --path . -- --test --bot --mode=story --mission=2 --until=3 --god --fast --limit=200
```

Navigation routes:

```bash
godot --headless --path . tests/paths.tscn
```

## Project layout

- `scripts/`: game code (GDScript). `scripts/world/` builds the map.
- `assets/`: optimised game assets.
- `blender/`: editable Blender sources.
- `tools/`: scripts that process models, textures, sounds and voices.
- `tests/`: automated tests and picture tools.

## Licences

The code is under the MIT licence. Models, textures, sounds and fonts keep their own licences. [CREDITS.md](CREDITS.md) lists every source.

This is a work of fiction. The shops, the station and the people in it are invented.
