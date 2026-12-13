#!/bin/bash
set -euo pipefail
cd /mnt/wsl/PHYSICALDRIVE1p1/projects/trx64u-megadrive
ROOT=/mnt/wsl/PHYSICALDRIVE1p1/projects/trx64u-megadrive
exec tools/pack_core.sh megadrive --bit "$ROOT/build/megadrive/out/megadrive.bit"
