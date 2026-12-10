#!/usr/bin/env bash
set -euo pipefail

region=$(slurp) || exit 0
[[ -n $region ]] || exit 0
grim -g "$region" - | bash "${1:-${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/ii/scripts/search-image.sh}"
