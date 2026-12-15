#!/usr/bin/env bash
# один кусок сборки: компилим, пока есть время
set -uo pipefail
cd "$TOP" || exit 1
export USE_CCACHE=1 CCACHE_EXEC=/usr/bin/ccache CCACHE_DIR=$TOP/out/.ccache CCACHE_BASEDIR=$TOP CCACHE_COMPILERCHECK=content
mkdir -p "$CCACHE_DIR"
ccache -M 8G >/dev/null; ccache -z >/dev/null

bash vendor/blueos/scripts/apply-patches.sh || { echo "Патчи BlueOS не встали"; exit 1; }
source build/envsetup.sh
if [ -n "${REPOPICK:-}" ]; then repopick $REPOPICK || exit 1; fi

MIN=$(( (DEADLINE - $(date +%s)) / 60 ))
[ $MIN -gt 30 ] || { echo "На сборку не осталось времени: синк слишком долгий"; exit 1; }
echo "Времени на сборку: $MIN мин"

timeout -s INT -k 5m ${MIN}m bash -c 'source build/envsetup.sh && breakfast a12s userdebug && m bacon -j$(nproc)' 2>&1 | tee slice.log
rc=${PIPESTATUS[0]}

ccache -s
MISS=$(ccache --print-stats | awk '$1=="cache_miss"{print $2}')
HIT=$(ccache --print-stats | awk '$1=="direct_cache_hit"||$1=="preprocessed_cache_hit"{s+=$2} END{print s+0}')
df -h "$TOP"

if [ $rc -eq 0 ]; then
    echo "state=done" >> "$GITHUB_OUTPUT"
elif [ $rc -eq 124 ] || [ $rc -eq 137 ]; then
    if [ "${MISS:-0}" -eq 0 ]; then
        echo "За кусок ничего нового не скомпилилось (хиты: $HIT), цепочка не сойдётся"; exit 1
    fi
    echo "state=continue" >> "$GITHUB_OUTPUT"
else
    exit $rc
fi
