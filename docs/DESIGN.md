# Beeautiful Remake — Design Notes

## What the original was

- C# / XNA Game Studio 4.0, ~2015 (CSC427 course project).
- 2D top-down-ish shooter, player is a bee (Jerry Seinfeld).
- Files: `Game1.cs`, `GameObject.cs`, `Player.cs`, plus assets.

## Mechanics to preserve

1. **Player**: Jerry the bee. Moves in 2D.
2. **Sting**: rapid-fire venomous shots. Starts at level 1 (slow, tiny, minuscule damage).
   Levels up after **20 fresh kills**; fully leveled = **five** simultaneous superpowered stings.
3. **Shield**: brief invincibility, then runs out.
4. **Lives**: five chances before "his soul is lost forever".
5. **Enemies**: bugs that don't like him or his show.
6. **Boss**: **Satanbug** — defeating him restores Jerry's humanity.

## New requirement: joystick support

- Must work with a physical joystick / gamepad out of the box (plug in, play).
- Keyboard stays as fallback.
- Prefer an engine/input layer with first-class gamepad support rather than hand-rolled
  XInput.

## Engine shortlist

| Option | Pros | Cons |
|---|---|---|
| **Godot 4** | First-class gamepad (InputMap + joypad events), open source, easy 2D | New engine to learn |
| **Love2D** | Tiny, Lua, joystick built in | DIY everything else |
| **MonoGame** | Closest spiritual successor to XNA (C#) | No built-in gamepad abstraction, needs SDL plumbing |
| **Web (canvas + Gamepad API)** | Runs anywhere, gamepad API is trivial | Less "native game" feel |

No decision yet.
