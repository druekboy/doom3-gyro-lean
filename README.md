# DOOM 3 BFG: Gyro Lean

Analog gyro leaning (and the rest of the Half-Life 2: Gyro Lean feature set)
for DOOM 3 BFG Edition, built on [RBDOOM-3-BFG](https://github.com/RobertBeckebans/RBDOOM-3-BFG).

- `src/` holds only the files we change, laid over RBDOOM-3-BFG at the commit
  pinned in `.github/workflows/build.yml`.
- Every push builds `RBDoom3BFG.exe` on GitHub Actions (Actions tab -> latest
  run -> Artifacts).

## Install

1. Unpack the official RBDOOM-3-BFG 1.6.0 release into your DOOM 3 BFG Edition folder.
2. Replace `RBDoom3BFG.exe` with the one from the build.

RBDOOM-3-BFG and DOOM 3 BFG Edition source code are GPLv3 (see the RBDOOM-3-BFG
repository for its license and exceptions); our changes are under the same license.
