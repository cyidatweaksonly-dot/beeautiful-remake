# Beeautiful — Remake

A 2026 revival of **Beeautiful** (2015, C#/XNA) — [original repo](https://github.com/chrismcfee/Beeautiful).

## The premise (preserved verbatim from the 2015 README)

Jerry Seinfeld, once a proud actor, has been captured by the cruel insect goddess and
transformed into a bee. **A killer destroyer bee.** The kind that can rapid fire
superpowered venomous stings at once (FIVE OF THEM) if leveled up fully. Unfortunately,
Jerry must start at level one in the beginning. Level One has a very basic slow tiny sting
that does miniscule damage but gets leveled up after twenty fresh kills.

The only protection Jerry is granted is a small shield that can make him invincible for a
few seconds but then runs out. The insect goddess gave him only five chances of survival
before his soul is lost forever. His new goal in life is to survive and avoid being killed
by the other bugs that don't like him or his show. The only way to restore his humanity is
to defeat the devil, **Satanbug**, himself.

Will Jerry make it out alive? **His fate is in your hands.**

## Why a remake

- The original was built on **XNA**, which has been dead for a decade.
- We want **joystick / gamepad support** — no more keyboard-only controls.
- The mechanics are small; the premise is timeless. The source of truth is the README.

## Controls (target)

| Action | Keyboard | Gamepad |
|---|---|---|
| Move | WASD / arrows | Left stick or D-pad |
| Fire sting | Space | A / Cross |
| Shield | Shift | B / Circle (hold) |
| Pause | Esc | Start |

Mapping should be configurable; **any** controller the OS exposes (XInput / evdev / SDL
GameController) should work without a config file.

## Tech

**Godot 4.8**, orthographic-3D view ("faux 3D": real geometry, no perspective
distortion). See [design notes](docs/DESIGN.md) for how the original played
and where the remake differs.

## Running

1. Install Godot 4.8 (standard build).
2. Open `project.godot` in the editor, or run `godot --editor --path .` from this directory.
3. Press **F5** (Play).

## What works in the scaffold

Move the bee with WASD, arrows or the left stick. Hold Space or A
to fire in the last movement direction. Tap Shift or B to preview the shield
for three seconds. [Input setup](scripts/input_setup.gd) registers the bindings
at startup. D-pad movement and pause are still pending.

## 3D models

![Player bee, yellow and red bees, small and large beetles, and Satanbug in the Godot preview](docs/models.png)

**F6 runs the active scene tab.** Stop any running scene with **F8**, then
double-click [model_preview.tscn](model_preview.tscn) in Godot's **FileSystem**
panel. Check that `model_preview` is the active tab above the viewport and
press **F6**. A single click in FileSystem only selects the file.

After the editor has imported the models, you can also launch the viewer from
the project directory with `godot --path . res://model_preview.tscn`.

Click a model to inspect it, drag to rotate, use Left/Right
to browse and press Esc to see the lineup again. Sizes are adjusted for display.
Only the player appears in the main scene so far.

Each [GLB](models/) faces +Z and includes vertex colors and a looping `Idle`
clip. The files can be edited directly in a 3D editor. To rebuild them from
the [Python source](tools/models/), run `python3 tools/models/build.py` from
the project root. This overwrites all six GLBs, including any manual edits.

### Finale preview

Double-click [finale_preview.tscn](finale_preview.tscn) and press **F6** to
fly the player between the two oversized Satanbugs. The bosses animate in
place for this [size comparison](docs/finale.png). Their attacks and hit
detection are still to come.

## Provenance

Original: 2015, C# / XNA Game Studio, CSC427. Music in the original was ripped from
*Touhou 6 — Embodiment of Scarlet Devil*. The remake should not ship copyrighted music;
placeholder/original audio only.
