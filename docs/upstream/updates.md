# Newer blocks and SDKs; moving an older fork

Nothing in your repository changes unless you change it.

## Look and update

With [`trx64mc-cli`](https://github.com/trx64-mc/sdk-foundation#start-a-core-with-trx64mc-cli) and a folder of downloaded releases (`store`):

```
trx64mc-cli outdated --store store            # which blocks and which SDK have something newer
trx64mc-cli diff ID --store store             # what would change
trx64mc-cli update ID --store store           # merge it into your files; review and commit it yourself
```

An update keeps your own changes: the original, the newer version and your file are merged, and a conflict stops it before anything is written. The SDK is the selection `sdk`.
`python3 tools/sdk_pin.py sdk-<x.y.z>` moves `sdk.pin` too, and `trx64.toml` `[sdk] release` tries an SDK without moving the pin.

A changed gateware file moves the bitstream key, so the next run needs Vivado or a published entry ([build-local.md](build-local.md)). A new SDK alone does not.

The scripts and workflows are yours after you copied them; there is no merge from this repository any more. Look here when you want something newer and take what you need.

## Both FPGA parts

The board exists with two FPGAs: the XC7A50T (`t50`) and the XC7A100T (`t100`). A `.cor` is for one of them, and the host refuses the other part's file. A repository that
does nothing builds the 50T as before. To build both from one commit, take over from here:

1. Copy whole (new files): `tools/build_part.py`, `tools/cor_part.py`, `tests/tools/test_parts.py`.
2. Copy whole when you did not change them: `ci/bits.py`, `ci/builder_bits.sh`, `ci/dispatch.py`, `ci/lane.sh`, `ci/release.py`, `ci/ephemeral/vivado_build.sh`,
   `tools/build_local.sh`, `tools/pack_core.sh`, `tests/tools/test_sdk_built.py`, `.github/workflows/matrix.yml`.
3. `ci/keys.py`: copy it whole, then put your own lines `BUILD_FILES = ...` and `CORE_KEYS = ...` back: a change of either moves your 50T key. `tools/trx64cfg.py` and
   `ci/lint.sh`: merge the change into yours (repositories differ in them).
4. In `.github/workflows/pipeline.yml` move the registry's commit in both `uses:` lines to one that keeps the other part's table (the registry's README, "Two parts, one entry").
5. Do **not** take `tools/build_core.sh`, `tools/build_core.tcl` or `tools/stage_core.py`: they are in the 50T key and did not change for this.
6. Add `parts = ["t50", "t100"]` to `cores/<id>/core.toml`.

A repository that builds on a builder (`ci/builder_bits.sh`) takes two steps, not one: first the new scripts (steps 1 to 5) to `main`, and in a second change the `parts` line (step 6). The
builder works out the entry names it allows with the key code of `main`, so a change that brings the 100T names and asks for them in the same commit is refused as key drift.

`python3 ci/keys.py <id>` must print the same entry before and after.

Then check the core itself. `python3 tools/build_part.py <id>_100t --stage-only` stops when

- the lines `set part xc7a50tfgg484-1` and `set fpga_type 2` are not there exactly once in the staged Tcl files (your own `build.tcl` or a file it sources);
- a staged `.tcl`, `.xdc`, `.prj` or `.xci` file names the 50T: a MIG project needs a version for the 100T.

By eye: `LOC`, `BEL` and `pblock` lines (`.xdc`, `.tcl`, `(* LOC *)` in Verilog, `attribute` in VHDL) with slice, block RAM, DSP or clock sites. The sites of the two parts differ: `SLICE_X26Y120`
is on the 50T and not on the 100T. Vivado warns and places such a cell anywhere, so `tools/build_part.py` makes that warning red. The pins are the same on both parts. The IP cache
(`tools/vivado_lib.tcl` `trx_ip`) has the part in its key already. Timing is a new result: the 100T is a larger chip with the same speed grade, and each part must meet it.

A missing 100T bitstream turns the core's lane red, and no release is made: a release holds both parts or, without the line, one. Vivado runs twice for a changed gateware file.

## An older fork with a `blocks/` folder and no `blocks.pin`

It keeps working as it is: `blocks/` holds its files. Do not merge this repository's `main` into it any more. `adopt` needs `blocks.pin` and a
`blocks.lock` for each core, so make them first:

1. Commit everything and keep a copy of `build/<id>/stage` of each core after `tools/build_core.sh <id> --stage-only`.
2. `git fetch https://github.com/trx64-mc/core-example.git main`, then
   `git checkout ab7db40 -- blocks.pin tools/blocks_pin.py tools/trx64cfg.py`.
3. `git rm blocks/gideon/VENDOR.md` (a document the kit does not have).
4. `python3 -I tools/blocks_pin.py lock <id>` for each core. It names every file it does not know: a change of yours, or an old version. Move each to
   `cores/<id>/override/<folder>/<path>` for every core, remove it from `blocks/`, and run it again. An old `blocks/host/bootrom_pkg.vhd` (before
   `c1e2ec0`) is the host's boot ROM: a core with it can stay black with Core program = Flash. Take the newer file instead.
5. Commit, then go on with the next section. Delete `blocks/` too in its step 3. In step 4 the only differences are the added `contract/` folder and
   `vendor/gideon/VENDOR.md`.

## An older fork (`blocks.pin`, `blocks.lock`)

It keeps working as it is: its build fetches the foundation commit it is pinned to. The last commit of this repository in that form is `ab7db40`. To give the fork its own files:

1. Commit everything. Download the kit that holds your blocks into `store` (`kit-0.1.0` covers the pins up to 2026-12-21).
2. `trx64mc-cli adopt --core <id> --store store` for each core. It copies the files, writes `stage.toml` and the source history, and names what to do next. Two cores that
   need different versions of one file: it prints the `--map` to use.
3. Take `tools/build_core.sh`, `tools/build_core.tcl`, `tools/stage_core.py`, `tools/layer2_ports.py`, `tools/trx64cfg.py`, `ci/keys.py`, `ci/bits.py` and `ci/lint.sh` from here; delete `tools/blocks_pin.py`, `tools/check_no_copies.py`,
   `tools/check_ownership.py`, `tools/new_core.py`, `tools/sync_from_multicore.py`, `ci/upstream.toml` and their tests.
4. `tools/build_core.sh <id> --stage-only` before and after must give the same files. `git revert` of the adoption brings the old form back.

## The registration script is gone (2026-12-22)

`trx64mc-cli setup-publish` does what `tools/register.py` did, and more (it keeps the key, registers the account once, sets both secrets and `trx64.toml`). This repository no longer has
`tools/register.py`, `tools/registry_register.py`, `.github/workflows/registry-register.yml`, `tests/tools/test_registry_register.py`, its step in `ci/lint.sh`, and `registry_current` and its two note texts in
`tools/trx64cfg.py`.

A fork that still has these files keeps working: the script and its workflow use only your own secrets. When you take newer files from here, delete those four files, the step "the registration at the registry
(fake GitHub)" in your `ci/lint.sh`, and `registry_current` with `STALE_REGISTRY_NOTE` and `REGISTRY_NOTE_OFF` in your `tools/trx64cfg.py` (nothing else calls them). Then, in each repository you publish from:

```
trx64mc-cli setup-publish
```

A repository that is set up already finds both secrets and `trx64.toml` in order and says so. The variable `REGISTRY_SSH_PUB` is not read by anything any more: `gh variable delete REGISTRY_SSH_PUB --repo OWNER/NAME`.
