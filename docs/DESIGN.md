# Beeautiful Remake — Design Notes

## What the original was

*Beeautiful* (CSC427, 2015) is a vertically scrolling arcade shooter. In the
[original premise](../README.md#the-premise-preserved-verbatim-from-the-2015-readme),
an insect goddess turns Jerry Seinfeld into a bee. The other bugs hate him or
his show. He gets five chances to defeat Satanbug and win back his humanity.
The [victory screen][victory] adds the punch line: “KRAMER HUGS YOU DEARLY!”

The story promises a “killer destroyer bee” and hands the player one tiny sting.
Earning a screen full of firepower is the payoff. A boss is coming on a timer,
so every chance to chase a kill comes with a risk: getting hit costs a life
and wipes out the weapon upgrades you were counting on for the fight.

## How a run worked in XNA

The [XNA Game Studio 4.0 project][project] builds the C# files under
`Beeautiful/Beeautiful/Beeautiful/`. The loose C# files at the root belong to
an earlier demo.

- **Dodge while firing.** The player starts low on the screen and can move
  anywhere inside its edges. The main [stings][sting] fly up the screen even
  while the player retreats or slides sideways. Lining up a shot means moving
  into the right column.
- **Choose what to shoot.** Yellow bees steer toward the player and fire down.
  [Large beetles][beetles] split into two to five small ones when destroyed.
  Beetles also [block enemy shots][collisions], so shooting one can trade
  cover for a cluster of targets. Holding the shield absorbs shots and damages
  bugs on contact.
- **Protect the streak.** Small beetles, large beetles and bees award one, two
  and three credits respectively. Each credit adds 100 points. [Respawning][respawn]
  keeps the score, refills the shield and resets the kill counter and weapon.
- **Survive two [boss encounters][bosses].** A warning sounds at 40 seconds;
  one Satanbug appears at 50 with red bees. Once it's dead and 60 seconds have
  elapsed, a denser wave begins. The next warning comes at 120 seconds, followed
  by two Satanbugs at 130. Victory requires both defeated and 140 seconds elapsed.
  All times are measured from the start of the run.

## Mechanics to preserve

1. **Player**: Jerry the bee. Moves in 2D.
2. **Sting**: rapid-fire venomous shots. Starts at level 1 (slow, tiny, minuscule damage).
   Levels up after **20 fresh kills**; fully leveled = **five** simultaneous superpowered stings.
3. **Shield**: brief invincibility, then runs out.
4. **Lives**: start with five chances before "his soul is lost forever".
5. **Enemies**: bugs that don't like him or his show.
6. **Boss**: **Satanbug** — defeating him restores Jerry's humanity.

The README governs the remake where the two accounts differ:

- **First upgrade:** the [XNA checks][upgrades] use **more than** 20, 80 and
  125 weighted credits. Seven yellow bees could earn the first upgrade. The
  remake requires 20 kills regardless of the points awarded.
- **Full power:** the [XNA volleys][volleys] go from one sting to one stronger
  sting, then two, then four (two straight and two diagonal). The remake
  delivers five.
- **Five starting lives:** the [XNA loop][lives] checks for game over below
  zero but advances boss encounters only above zero. The remake ends the
  run at zero and awards an extra life for each level cleared.

## New requirement: joystick support

- Must work with a physical joystick / gamepad out of the box (plug in, play).
- Keyboard stays as fallback.
- Prefer an engine/input layer with first-class gamepad support rather than hand-rolled
  XInput.

## Engine: chosen — Godot 4.8

The [orthographic camera](../scripts/world.gd) looks down at the XZ plane.
Keep hits on that plane so players can judge gaps between shots. Put depth in
the scenery underneath, the bank of the bee on a turn and the shield around it.

## Current playable build

### Campaign progression

The [run controller](../scripts/run.gd) tracks the level and the phase within
it: introduction, wave, boss fight or boss defeat. The three-second introduction shows the
route, location and a tip. Between levels, the field clears and Jerry returns
to the starting position with a full shield. Score, kills on the current
life and weapon upgrades carry over. Retry starts over in Clover Meadow.

Clearing a level adds one life, including on the last level. The next intro
or victory screen shows **1UP** and the new total. Above five lives the HUD
switches from a row of hearts to a numeric count. The 99-life shortcut is
available only in editor and debug builds.

| Level | Wave time | Enemies and progression |
|---|---:|---|
| Clover Meadow | 60 s | A guaranteed splitting beetle opens a mixed wave of beetles and yellow bees. |
| Lily Pond | 64 s | Three beetles cross from one bank while a yellow bee fires from the opposite bank. The banks switch each formation. |
| Amber Hive | 72 s | Rows of four leave a moving gap across five lanes. Red bees dive ahead of the row. The wave ends with Satanbug (440 HP). |
| Moonlit Grove | 64 s | A faster swarm with more gunners and weaving beetles leads into Queen Luna (575 HP). |
| Crystal Cavern | 60 s | Skimmers fly diagonally in pairs, firing across the field. Prismwing (600 HP) follows. |
| Briar Hollow | 64 s | Spinners fire two offset rings before dropping straight down. Thorn Weaver (650 HP) guards the exit. |
| Cinder Rift | — | The two giant Satanbugs (450 HP each) enter together after the introduction. Defeat both to win. |

The HUD clock counts combat time. Satanbug arrives at 3:16. The Grove has
its own timer, so you always get the full 64 seconds of swarm after his
defeat. Each wave that leads to a boss ends with a ten-second countdown.
Boss fights have no time limit. Each boss shows its remaining
HP and spins into a burst of sparks at zero. The surviving twin keeps fighting.
When the last boss falls, the field clears and the combat clock stops for the
1.1-second defeat animation before the next intro or victory. The optional
**Enemy explosions** setting adds staggered blasts to the boss animation
and makes ordinary enemies tumble and scatter shards. Only the artwork
survives the killing blow, so these effects cannot block shots or hurt Jerry.

The [scenery](../scripts/landscape.gd)
uses a separate random seed for each location so changes to the flower beds,
lily pads, combs, mushrooms, crystals, vines or lava rocks leave enemy spawns unchanged.

### Combat

The [player](../scripts/player.gd)
stays in a fixed 16:9 arena and fires up-screen while banking into turns.
The shield stores four seconds of charge. A full refill takes 16 seconds.
Running it empty locks it until the refill finishes. Respawn protection lasts
four seconds and does not consume charge.

One sting is added at **20, 40, 60 and 80** kills on one life. The outer shots
fan out from level three. The center sting, or the center pair together,
deals two extra points of damage to bosses. A direct volley therefore deals
3 to 7 damage as the weapon levels up. This keeps a respawned player in the
fight while giving the boss time to fire all three patterns at full power.

Yellow bees fire eleven shots in a fan aimed at the player. The [bugs](../scripts/bug.gd)
use small circular hit areas; each Satanbug has an oval body and two separate
claws. Satanbug fires six sweeping rows from his mouth, then six rows from
each claw. A claw locks its aim at the start of the burst. The twins stagger
their attacks and stay in separate lanes so the player can fly through the
middle.

[Queen Luna](../tools/models/luna.py) flies across the grove, slowing down
at the edges. Her body and both wings can take hits. Each wing fires a
16-shot ring every 0.68 seconds. The gaps shift in opposite directions on
successive volleys. At half health she adds a seven-shot fan every other
volley. In the reprise, the surviving Satanbug fires a ring at the start of
each mouth sweep.

[Prismwing and Thorn Weaver](../tools/models/guardians.py) each have a
vulnerable body and two broad hit areas covering the wings or legs.
Prismwing flies a figure eight and sweeps two nine-shot fans inward and
outward. At half health it adds five aimed shots every third volley.
Thorn Weaver pauses at the edges and fires crossing rows with a moving gap.
It adds a ring every other volley, then every volley at half health.

All hostile shots use the same 0.85 speed multiplier. The [gameplay checks](../tests/gameplay.gd)
sample 20 seconds of fire in all six waves and five fights, and exercise
level transitions, 1UP awards, explosions, boss attack changes, music and victory.

The [finale preview](../finale_preview.tscn) uses the game camera and player.
Each [final Satanbug](../models/final_satanbug.tscn) scales the original model
by 1.75. The two bosses span about six player wingspans each, leaving just over
two wingspans between the claws during the idle animation.

**Playtest:** Hold fire as the first beetle splits, dodge sideways, then line
up with a fragment. Can you tell which gap is safe? Track when the first
upgrade arrives and how often a player recovering from a death can defeat the
twins with the basic weapon.

## Engine shortlist (historic)

| Option | Pros | Cons |
|---|---|---|
| **Godot 4** | First-class gamepad (InputMap + joypad events), open source, easy 2D | New engine to learn |
| **Love2D** | Tiny, Lua, joystick built in | DIY everything else |
| **MonoGame** | Closest spiritual successor to XNA (C#) | No built-in gamepad abstraction, needs SDL plumbing |
| **Web (canvas + Gamepad API)** | Runs anywhere, gamepad API is trivial | Less "native game" feel |

## Music

One music player handles the [soundtrack](../README.md#soundtrack).
The six wave themes last 60, 64, 72, 64, 60 and 64 seconds. Each starts after the
intro and plays through any boss warning. Boss music starts on entry and
loops until the fight ends. Cinder Rift goes straight from the intro to the
Satanbug reprise. The effects-only build omits all ten recordings.

The nine original pieces use synthesized instruments and drums. Edit the
[score](../tools/music/score.py) to change the notes, chords and rhythms.
The [renderer](../tools/music/build.py) sets the tempo from the bar count
and duration. Queen Luna's theme uses two beats per 0.68-second ring attack.
The checked-in Ogg files are ready to play. To regenerate them, use Python
3.10+ with NumPy and FFmpeg with libvorbis:

```sh
python3 tools/music/build.py
godot --headless --import --path .
```

The renderer leaves the separate Satanbug recording untouched. Confirm
redistribution rights before including that recording in a release.
To recreate it from the local source video, move the existing Ogg aside
and run this from the project root. The duration trims the trailing silence.

```sh
ffmpeg -n -i satanbugsong.webm -map 0:a:0 -vn -map_metadata -1 \
  -t 128.04 -af volume=-4dB -c:a libvorbis -q:a 6 audio/satanbug.ogg
godot --headless --import --path .
```

[project]: https://github.com/chrismcfee/Beeautiful/blob/7e4d0c2/Beeautiful/Beeautiful/Beeautiful/Beeautiful.csproj#L75-L89
[victory]: https://github.com/chrismcfee/Beeautiful/blob/7e4d0c2/Beeautiful/Beeautiful/Beeautiful/Game1.cs#L924-L927
[sting]: https://github.com/chrismcfee/Beeautiful/blob/7e4d0c2/Beeautiful/Beeautiful/Beeautiful/Sting.cs#L47-L61
[beetles]: https://github.com/chrismcfee/Beeautiful/blob/7e4d0c2/Beeautiful/Beeautiful/Beeautiful/Beatle.cs#L50-L76
[collisions]: https://github.com/chrismcfee/Beeautiful/blob/7e4d0c2/Beeautiful/Beeautiful/Beeautiful/Game1.cs#L822-L866
[respawn]: https://github.com/chrismcfee/Beeautiful/blob/7e4d0c2/Beeautiful/Beeautiful/Beeautiful/Player.cs#L291-L309
[lives]: https://github.com/chrismcfee/Beeautiful/blob/7e4d0c2/Beeautiful/Beeautiful/Beeautiful/Game1.cs#L470-L481
[bosses]: https://github.com/chrismcfee/Beeautiful/blob/7e4d0c2/Beeautiful/Beeautiful/Beeautiful/Game1.cs#L492-L598
[upgrades]: https://github.com/chrismcfee/Beeautiful/blob/7e4d0c2/Beeautiful/Beeautiful/Beeautiful/Player.cs#L130-L144
[volleys]: https://github.com/chrismcfee/Beeautiful/blob/7e4d0c2/Beeautiful/Beeautiful/Beeautiful/Player.cs#L234-L267
