# Provenance of Mega Drive

Where the files of [zdooder/trx64u-megadrive](https://github.com/zdooder/trx64u-megadrive) come from.

| Path | Source |
|---|---|
| `cores/megadrive/` | this repository, started from `cores/example/` of [Jondalar/TRX64U-MC-CoreExample](https://github.com/Jondalar/TRX64U-MC-CoreExample) by `tools/new_core.py` |
| `cores/megadrive/rtl/fpgagen/` except the four files below | [robinsonb5/fpgagen](https://github.com/robinsonb5/fpgagen) commit `1ed62e4853b7f1a81c7885295fc44257b1ec70b2` (Gregory Estrade's sources, as that tree carries them). Its `jt12` submodule is `bff2df464cdc825493e4700abce5e125df84f292`. `md_machine.vhd` is `virtual_toplevel.vhd` with the board, the OSD and the SDRAM controller removed. `vdp.vhd` gains `PIX_CE` and `H40_MODE`. `gen_fm.vhd` is kept and not instantiated |
| `cores/megadrive/rtl/fpgagen/zram.vhd`, `vdp_colinfo.vhd`, `vdp_objinfo.vhd`, `md_mem.vhd` | written here. Same ports as the Altera and Chameleon parts they stand in for; those parts are not in this repository |
| `cores/megadrive/rtl/jt12/` | [jotego/jt12](https://github.com/jotego/jt12) commit `bff2df464cdc825493e4700abce5e125df84f292`, every `hdl/*.v` of that commit. `lut.vh` and `jt12_mmr_sim.vh` sit beside them for `` `include ``; the simulation include is empty unless `SIMULATION` is set |
| everything `ci/upstream.toml` gives to upstream | [Jondalar/TRX64U-MC-CoreExample](https://github.com/Jondalar/TRX64U-MC-CoreExample); each folder's `FROM` names its own source, commit and edits |
| the SDK | not in git: `sdk.pin` names the release of TRX64U MultiCore and its SHA-256 |
| the build, simulation and emulator images | not in git: `ci/images.env` names them by digest |

<!-- List here every file of cores/megadrive/ that came from elsewhere: source, commit or version, licence, edits. -->

No ROM, disk image or firmware image is in this repository or in a `.cor` it publishes.
