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
4. **Lives**: five chances before "his soul is lost forever".
5. **Enemies**: bugs that don't like him or his show.
6. **Boss**: **Satanbug** — defeating him restores Jerry's humanity.

The README governs the remake where the two accounts differ:

- **First upgrade:** the [XNA checks][upgrades] use **more than** 20, 80 and
  125 weighted credits. Seven yellow bees could earn the first upgrade. With
  20 actual kills required, playtest how often players get it before the
  40-second warning.
- **Full power:** the [XNA volleys][volleys] go from one sting to one stronger
  sting, then two, then four (two straight and two diagonal). The remake
  promises five. The intermediate thresholds are open for playtesting.
- **Five lives:** the [XNA loop][lives] checks for game over below zero but
  advances boss encounters only above zero. End the run on the fifth death
  to avoid leaving the player stranded at zero.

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

The [run controller](../scripts/run.gd) uses the XNA encounter times, weighted
scores and beetle splits described above. The [player](../scripts/player.gd)
stays in a fixed 16:9 arena and fires up-screen while banking into turns.
The shield stores four seconds of charge. A full refill takes 16 seconds.
Running it empty locks it until the refill finishes. Respawn protection lasts
four seconds and does not consume charge.

The first balance pass adds one sting at **20, 40, 60 and 80** kills on one life.
The outer shots fan out from level three. The [bugs](../scripts/bug.gd) use
small circular hit areas; each Satanbug has an oval body and two separate
claws. Bosses alternate between wide volleys and aimed shots. The twins stay
in separate lanes so the player can fly through the middle.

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

## Audio / final boss theme

- Original 2015 build used the Touhou 6 OST (ripped).
- **Final boss (Satanbug) theme candidate:** *U.N. Owen Was Her?* (Flandre Scarlet's theme).
  - Original: https://youtu.be/8jJZA-O_B78 ("UN Owen Was Her - Full version")
  - Metal remake by **RichaadEB**: https://open.spotify.com/track/2XzbqH2TX8rAHEsDdziR0R
- Neither is licensed for redistribution — placeholder/own audio until that's resolved;
  the Spotify/RichaadEB metal version is the preferred reference for the boss fight's feel.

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
