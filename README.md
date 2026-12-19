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
distortion). See `docs/DESIGN.md`.

## Running

1. Install Godot 4.8 (standard build).
2. Open `project.godot` in the editor.
3. Press **F5** (Play).

## Controls

| Action | Keyboard | Gamepad |
|---|---|---|
| Move | WASD / arrows | Left stick or D-pad |
| Sting | Space | A |
| Shield | Shift | B |
| Pause | Esc | Start |

Gamepad bindings are registered at startup by `scripts/input_setup.gd` — plug in
any XInput/SDL controller Godot can see and it works with no configuration.

## Provenance

Original: 2015, C# / XNA Game Studio, CSC427. Music in the original was ripped from
*Touhou 6 — Embodiment of Scarlet Devil*. The remake should not ship copyrighted music;
placeholder/original audio only.
