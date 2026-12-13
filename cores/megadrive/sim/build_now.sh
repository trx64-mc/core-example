#!/bin/bash
set -euo pipefail
export PATH="/opt/Xilinx/Vivado/2024.1/bin:${PATH}"
export HOME="${HOME_VIVADO:-/tmp/vivado-home}"
mkdir -p "$HOME"
cd /mnt/wsl/PHYSICALDRIVE1p1/projects/trx64u-megadrive
exec tools/build_core.sh megadrive
