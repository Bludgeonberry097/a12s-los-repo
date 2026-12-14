#!/usr/bin/env bash
set -o pipefail
TOP=${TOP:-$HOME/a12s-build}
cd "$TOP" || exit 1
export USE_CCACHE=1 CCACHE_EXEC=$(command -v ccache)
ccache -M 50G

# патчи BlueOS: падаем, если хоть один не встал
bash vendor/blueos/scripts/apply-patches.sh || { echo "Патчи BlueOS не встали"; exit 1; }

# set -e тут нельзя: envsetup и breakfast с ним ломаются
source build/envsetup.sh

# правки камеры и HWC из релиза a12s-dev
if [ -n "${REPOPICK:-}" ]; then repopick $REPOPICK || exit 1; fi

breakfast a12s "${VARIANT:-userdebug}" || exit 1
m bacon
