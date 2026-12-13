# Build Mega Drive

## On your machine

Linux on x86-64, docker, and your own `vivado-env:2024.1` image (Vivado 2024.1 is not redistributable:
[docs/upstream/runner-local.md](docs/upstream/runner-local.md#the-vivado-env-image)).

```
tools/build_local.sh megadrive
```

builds the bitstream, the app and `build/megadrive/megadrive.cor`, and prints WNS, the size and the SHA-256 of the `.cor`.
`--publish` (with `GITHUB_TOKEN`) also publishes the bitstream under its key, so the pipeline finds it. Details:
[docs/upstream/build-local.md](docs/upstream/build-local.md).

If Vivado hangs after synth with three `[vivado] <defunct>` children (host PID 1 is `timeout` and never reaps them; the
watchdog's `kill(pid, 0)` keeps succeeding), kill that container and rebuild with `docker run --init` around the same
`nice -n 15 timeout 4h tools/build_core.sh megadrive` line that `tools/build_local.sh` uses. `--init` (tini) reaps the
zombies so place/route can continue. Do not patch `tools/build_local.sh` in this fork: it is upstream's.

On macOS (arm64) without docker run only the lint (`ci/lint.sh tree`, `ci/lint.sh core:megadrive`) and `tools/sdk_pin.py --fetch`; the app link
needs a RISC-V GCC with newlib or docker, Vivado needs Linux x86-64 ([docs/upstream/build-local.md](docs/upstream/build-local.md#what-runs-on-which-machine)).

## In the pipeline

Every push runs lint, the app, the `.cor` and the emulator round ([docs/upstream/pipeline.md](docs/upstream/pipeline.md)). Where
Vivado runs is `trx64.toml` `[vivado] host`: `none`, `local`, `ephemeral`, or `builder` (the maintainer's builder, for a repository it has a row for).

The pipeline runs on GitHub only ([docs/upstream/fork.md](docs/upstream/fork.md)).

## Without Vivado

`tools/pack_core.sh megadrive --app-only` links the app. `ci/lint.sh core:megadrive` checks the ports, the stage and the app against
the pinned SDK.
