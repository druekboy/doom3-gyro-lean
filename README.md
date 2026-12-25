# DOOM 3 BFG: Gyro Lean

Analog gyro leaning (and the rest of the Half-Life 2: Gyro Lean feature set)
for DOOM 3 BFG Edition, built on [RBDOOM-3-BFG](https://github.com/RobertBeckebans/RBDOOM-3-BFG).

- `src/` holds only the files we change, laid over RBDOOM-3-BFG at the commit
  pinned in `.github/workflows/build.yml`.
- Every push builds `RBDoom3BFG.exe` on GitHub Actions (Actions tab -> latest
  run -> Artifacts).

## Install

1. Unpack the official RBDOOM-3-BFG 1.6.0 release into your DOOM 3 BFG Edition folder.
2. Replace `RBDoom3BFG.exe` with the one from the build (the `build` branch always
   holds the latest one).
3. Copy `cfg/autoexec.cfg` to `base/autoexec.cfg` (keeps the game's own gamepad
   mode off so the mod can read the controller, and binds the controller buttons).

## What it does

- Triggers (the Alpakka sends the controller's roll on them): analog lean. The eye
  moves sideways and stops at walls, the camera rolls with an ocular counter-roll
  (leans under 10 degrees don't tilt the screen), the gun tilts by the full lean
  with weight (heavier guns trail more), and the gyro aim is turned back by the
  counter-roll so gyro moves follow the screen.
- Left stick: movement (quadratic curve), mixed with mouse and keyboard.
- Controller buttons: JOY keys, mixed with mouse and keyboard.
- Settings: type `glean_` in the console.

RBDOOM-3-BFG and DOOM 3 BFG Edition source code are GPLv3 (see the RBDOOM-3-BFG
repository for its license and exceptions); our changes are under the same license.

## Christmas mode

`glean_xmas 1` (on by default) makes monsters bleed snow and Christmas decorations; monsters that would
gib burst into presents and ornaments. Copy the contents of `xmas/base` into the game's `base` folder.
`glean_xmas 0` brings the blood back, `glean_xmas_sound 0` mutes the bells, `glean_xmas_deco` (0-1) sets
how often a hit knocks out a decoration. The files are made by `tools/make_xmas.py`.
