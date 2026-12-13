# Licensing of Mega Drive

This repository is licensed under the GNU General Public License version 3 ([LICENSE](LICENSE)), as TRX64U MultiCore and
[Jondalar/TRX64U-MC-CoreExample](https://github.com/Jondalar/TRX64U-MC-CoreExample) are.

Files copied from elsewhere keep their own notices:

| Files | Licence |
|---|---|
| `blocks/gideon/` | Gideon Zweijtzer's 1541ultimate: GPL-3.0 |
| `blocks/host/hdmi_enc/`, `blocks/icepi/` | hdl-util/hdmi: MIT or Apache-2.0 (the licence files beside them) |
| the other files of `blocks/`, `ci/`, `tools/`, `tests/` | TRX64U MultiCore and [Jondalar/TRX64U-MC-CoreExample](https://github.com/Jondalar/TRX64U-MC-CoreExample): GPL-3.0 |
| `cores/megadrive/rtl/fpgagen/TG68.vhd`, `TG68_fast.vhd` | Tobias Gubener: LGPL-3.0-or-later |
| `cores/megadrive/rtl/fpgagen/T80/` | Daniel Wallner: BSD-style (notice in each file) |
| `cores/megadrive/rtl/fpgagen/vdp.vhd`, `vdp_common.vhd`, `gen_io.vhd`, `gen_fm.vhd`, `md_machine.vhd` | Gregory Estrade: BSD-style (notice in each file) |
| `cores/megadrive/rtl/fpgagen/os_rom.vhd` | no licence notice in the file; it is the boot stub fpgagen ships |
| `cores/megadrive/rtl/fpgagen/psg/` | Jose Tejada, 2017. The files name the author and carry no licence grant; they are the copies fpgagen ships |
| `cores/megadrive/rtl/jt12/` | Jose Tejada: GPL-3.0-or-later (the notice in `jt12.v`) |
| `cores/megadrive/` otherwise | GPL-3.0 |

<!-- Add a row for every file of cores/megadrive/ under another licence. -->

A `.cor` holds a bitstream made with AMD Vivado from these sources and an app linked from the SDK of TRX64U MultiCore.
