# Beeautiful — Remake

A 2026 revival of **Beeautiful** (2015, C#/XNA) — [original repo](https://github.com/chrismcfee/Beeautiful).

[![Beeautiful title screen with the goggle-wearing player bee flying over a meadow](docs/title.png)](#play)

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

## Play

**Windows x64:** Extract the ZIP and double-click `Beeautiful.exe`.

**GNU/Linux x86-64:** Extract the `.tar.gz`, open the `Beeautiful` directory
and run `./Beeautiful.x86_64`. If your file manager dropped the executable
permission, run `chmod +x Beeautiful.x86_64` first.

Both releases include the full soundtrack and run without an installer
or a separate copy of Godot. See [PLAY.txt](docs/PLAY.txt) for controls and tips.

**From source:** Open `project.godot` in **Godot 4.8** (standard build).
Let the editor import the models, then press **F5**.

Press **Space** or **A** on the title screen to play. The same buttons
start a new run after victory or game over.

| Action | Keyboard | Gamepad |
|---|---|---|
| Move | WASD / arrows | Left stick or D-pad |
| Fire up-screen | Hold Space | Hold A / Cross |
| Shield | Hold Shift | Hold B / Circle |
| Pause / resume | Esc | Start |
| Restart from pause or results | R | X / Square |
| Quit from a menu | Q | Y / Triangle |
| Graphics settings from a menu | G | RB / R1 |
| Toggle fullscreen | F11 or Alt+Enter | Back / Select |

Pause to click **Restart** for a fresh run in Clover Meadow with five lives
and zero score. **Quit** closes the game. You can click **Quit** and
**Fullscreen** on the title, pause or results screen. Restart and Quit are
disabled during flight.

Use the game’s own window for fullscreen. If Godot embeds the game in the
editor, launch it separately with `godot --path .`.

**Graphics:** Ray-traced shadows, stage lighting, ambient occlusion, bloom
and enemy explosions all start **off**. Enable **Enemy explosions** to see
defeated bugs tumble into colored shards and bosses erupt in shockwaves.
Open **Graphics** from the title, pause or results screen.
Click a row, or select it with Up/Down or the D-pad and toggle with Space
or A. Changes apply immediately and save locally in `user://graphics.cfg`.
Inside Graphics, **R / X** resets all effects to off and **Esc / B**
returns to the previous menu.

**Watch the blue beetles.** They block enemy shots. Destroy a large one and
it breaks into two to five smaller ones. Yellow bees aim fans of eleven shots
at you. Give them room and slip between the shots as the fan opens up.

- Every 20 kills on the same life adds a sting to your volley, up to five.
  The gold bar under **STING** tracks progress toward the next upgrade.
- The shield absorbs shots and hurts bugs on contact. You have four seconds of
  charge. Release it to recharge; empty it and you must wait for a full refill.
- A hit costs a life and resets your weapon. You keep your score and get a
  fresh shield and four seconds of protection. The run ends at zero lives.
- Satanbug sweeps the sky with his mouth, then aims a burst from each claw.
  Sidestep when a burst starts and line up the center of your volley for
  extra damage. Watch for diving red bees between the twins.

## Campaign

Start with **five lives** and earn a **1UP** for every level you clear, even
if you still have all five. The next intro or victory screen shows your new
total. Each new level refills your shield and keeps your score, kill streak
and stings. The line beneath the HUD fills as the wave progresses.

| Level | What to watch for |
|---|---|
| 01 · Clover Meadow | Split the big beetles among the flowers to build up your weapon. |
| 02 · Lily Pond | Beetles cross from alternating banks. Let them intercept the yellow bees’ shots. |
| 03 · Amber Hive | Follow the gap in the rows of bugs. **Satanbug** arrives at 3:16 on the game clock. |
| 04 · Moonlit Grove | Dodge weaving beetles for 64 seconds after defeating Satanbug. **Queen Luna** fires rings from both wings and adds aimed shots at half health. |
| 05 · Crystal Cavern | Pairs of skimmers cross from alternating sides. Follow **Prismwing** through a figure eight and dodge the sweeping fans from its wings. |
| 06 · Briar Hollow | Spinners hang in place for two rings, then drop. Look for the moving gap in **Thorn Weaver**’s diagonal rows. |
| 07 · Cinder Rift | The three-second intro leads straight to the **Satanbug reprise**. The surviving twin adds Luna’s ring to his mouth attack. |

**Defeat both giant Satanbugs to win.** There’s no time limit on any boss fight.

![All seven levels, from Clover Meadow through Crystal Cavern and Briar Hollow to the twins in Cinder Rift](docs/campaign.png)

## Tech

**Godot 4.8**, orthographic-3D view ("faux 3D": real geometry, no perspective
distortion). See [design notes](docs/DESIGN.md) for how the original played
and where the remake differs.

From the project directory:

```sh
godot --headless --import --path .
godot --path .
```

VSync follows the display's refresh rate with no additional FPS cap. Godot
interpolates player, enemy and projectile motion between simulation ticks
for smooth movement at 240 Hz and above. Input and combat still run at 60 Hz.
Use `godot --path . --print-fps` to measure the frame rate on your display.

The optional [shadow shader](shaders/ray_shadows.gdshader) traces rays from
the ground toward a disk of sky. It uses ellipsoids fitted to animated bodies,
wings, legs and claws. This runs in the Compatibility renderer on regular GPU shader
cores and requires no dedicated ray-tracing hardware.

After importing, run the [gameplay checks](tests/gameplay.gd) with
`godot --headless --fixed-fps 60 --script res://tests/gameplay.gd`. Repeat
with `--fixed-fps 240` or `--fixed-fps 480` to test intermediate frames.

### Build the desktop releases

Install the **Windows and Linux x86_64** templates for Godot 4.8 under
**Editor → Manage Export Templates**. On GNU/Linux, run
`./tools/package_release.sh` with `godot`, `curl`, `zip`, `tar`, `gzip` and
`sha256sum` on your PATH. The script downloads Godot's license notices
and runs the gameplay checks against the data embedded in each release
executable before writing the packages to `dist/`:

- `Beeautiful-Windows-x64.zip` — Windows executable, controls and licenses.
- `Beeautiful-Linux-x86_64.tar.gz` — GNU/Linux executable, controls and licenses.
- `SHA256SUMS` — run `sha256sum -c SHA256SUMS` from `dist/` to verify both archives.

The standalone executables are also in `dist/`. Windows may display a
publisher warning because the executable is unsigned. The Windows-only
`./tools/package_windows.sh` also builds an effects-only ZIP without music.

## 3D models

![The player, six regular enemies and four bosses in the Godot model preview](docs/models.png)

**F6 runs the active scene tab.** Stop any running scene with **F8**, then
double-click [model_preview.tscn](model_preview.tscn) in Godot's **FileSystem**
panel. Check that `model_preview` is the active tab above the viewport and
press **F6**. A single click in FileSystem only selects the file.

After the editor has imported the models, you can also launch the viewer from
the project directory with `godot --path . res://model_preview.tscn`.

Click a model to inspect it, drag to rotate, use Left/Right
to browse and press Esc to see the lineup again. Sizes are adjusted for display.

Each [GLB](models/) faces +Z and includes vertex colors and a looping `Idle`
clip. The files can be edited directly in a 3D editor. To rebuild them from
the [Python source](tools/models/), run `python3 tools/models/build.py` from
the project root. This overwrites all eleven GLBs, including any manual edits.

### Finale preview

Double-click [finale_preview.tscn](finale_preview.tscn) and press **F6** to
fly the player between the two oversized Satanbugs. The bosses animate in
place for this [size comparison](docs/finale.png). Use **F5** for the live fight.

## Soundtrack

Each wave has an original theme that starts with the first enemies and
runs for the length of the wave. The level intros leave room for the
launch and level-clear sounds. Pausing also pauses the music.

| Listen | Length | Arrangement |
|---|---:|---|
| [Clover Meadow](audio/clover_meadow.ogg) | 1:00 | Bright reed melody and offbeat chords |
| [Lily Pond](audio/lily_pond.ogg) | 1:04 | Swing rhythm with a mallet lead |
| [Amber Hive](audio/amber_hive.ogg) | 1:12 | Fast brass riff and picked bass |
| [Moonlit Grove](audio/moonlit_grove.ogg) | 1:04 | Flute over a rippling bell pattern |
| [Queen Luna](audio/queen_luna.ogg) | 0:43.52 | The Grove melody returns as a faster string duet |
| [Crystal Cavern](audio/crystal_cavern.ogg) | 1:00 | Chime melody over a syncopated bass line |
| [Prismwing](audio/prismwing.ogg) | 0:34.56 | Brass takes over the Cavern melody |
| [Briar Hollow](audio/briar_hollow.ogg) | 1:04 | Keyboard melody with offbeat chord accents |
| [Thorn Weaver](audio/thorn_weaver.ogg) | 0:32.64 | Strings and picked bass revisit the Hollow |

Each boss has a looping theme. Both [Satanbug](audio/satanbug.ogg)
fights use the same recording, which keeps playing
when the first twin falls. See [how to edit and render the music](docs/DESIGN.md#music).

## Credits

**Creative Director:** Michał Pando

**Daniel Mallon** created the original sprites for [*Beeautiful* (2015)](https://github.com/chrismcfee/Beeautiful).

**Original stage, Queen Luna, Prismwing and Thorn Weaver music:** [Score and synthesizer](tools/music/).

**Satanbug music:** [“U.N. Owen Was Her?”](https://open.spotify.com/track/2XzbqH2TX8rAHEsDdziR0R)
from RichaadEB’s [*Bullet Hell*](https://vgmdb.net/album/73941).
ZUN composed the original for *Touhou 6 — Embodiment of Scarlet Devil*.
RichaadEB arranged and performed this cover. Used with permission from
ZUN and RichaadEB. The composition and recording are separate from the
project's [MITNC-1.0 license](LICENSE).

## Provenance

Original: 2015, C# / XNA Game Studio, CSC427. The original used music from
*Touhou 6 — Embodiment of Scarlet Devil*. The remake synthesizes its
[sound effects](scripts/sounds.gd) at startup. Only include music cleared for
redistribution in public builds.

## License

[![License: MITNC-1.0](https://img.shields.io/badge/License-MITNC--1.0-red.svg)](https://github.com/the-shop/mitnc/blob/main/LICENSE)
