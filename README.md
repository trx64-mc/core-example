# Mega Drive

A core for TRX64U MultiCore on the C64 Ultimate and the Ultimate 64 Elite II (XC7A50T). The core is `cores/megadrive/`; its ID register
reads `MEGA`.

The machine is the Mega Drive as fpgagen implements it: a 68000, a Z80, the VDP, a YM2612 and an SN76489. A `.bin`, `.gen` or `.md` cartridge
(at most 4 MiB, no `.smd`, no battery RAM) is loaded from the file browser into DDR2. Two 3-button pads, FM, PSG and the FM limiter are
in the menu. The picture is the VDP's 320x224 (a 256-wide mode sits on the left) scaled 3x on HDMI. What fpgagen leaves out stays out:
no six-button pad, no interlace, no shadow/highlight.

## Get it

The pipeline publishes `megadrive.cor` as the pre-release `megadrive-<sha8>` of every push to `main`
([releases](https://github.com/zdooder/trx64u-megadrive/releases)). Copy it to `cores/` on the USB stick or the SD card and start it from the MultiCore
host menu. `manifest.json` and `SHA256SUMS` beside it give its SHA-256.

## Build

[BUILD.md](BUILD.md).

## Contribute

[CONTRIBUTING.md](CONTRIBUTING.md).

## Based on

A fork of [Jondalar/TRX64U-MC-CoreExample](https://github.com/Jondalar/TRX64U-MC-CoreExample). Its guides are in [docs/upstream/](docs/upstream/); this repository takes its
updates by merging its release tags ([docs/upstream/updates.md](docs/upstream/updates.md)).

## Licence

GPL-3.0 ([LICENSE](LICENSE)). Files copied from elsewhere keep their own notices ([LICENSING.md](LICENSING.md),
[PROVENANCE.md](PROVENANCE.md)).
