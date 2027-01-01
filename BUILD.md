# Build

## On your machine

Linux on x86-64, docker, and your own `vivado-env:2024.1` image (Vivado 2024.1 is not redistributable:
[docs/upstream/runner-local.md](docs/upstream/runner-local.md#the-vivado-env-image)).

```
tools/build_local.sh example
```

builds the bitstream, the app and `build/example/example.cor`, and prints WNS, the size and the SHA-256 of the `.cor`. `--publish`
(with `GITHUB_TOKEN`) also publishes the bitstream under its key, so the pipeline finds it. Details:
[docs/upstream/build-local.md](docs/upstream/build-local.md).

The example is built for both FPGA parts of the board (`cores/example/core.toml` `parts`): the command makes `example.cor` (XC7A50T) and `example_100T.cor`
(XC7A100T). `--part t50` or `--part t100` makes one.

## In the pipeline

Every push runs lint, the app, the `.cor` and the emulator round ([docs/upstream/pipeline.md](docs/upstream/pipeline.md)). This
repository builds its bitstreams on a rented server (`trx64.toml` `[vivado] host = "ephemeral"`,
[docs/upstream/runner-ephemeral.md](docs/upstream/runner-ephemeral.md)).

## Without Vivado

`tools/pack_core.sh example --app-only` links the app. `ci/lint.sh core:example` checks the ports, the stage and the app against the
pinned SDK. `ci/lint.sh tree` checks the configuration, the source history, the workflows and the scripts.
