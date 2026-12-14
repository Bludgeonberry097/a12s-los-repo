#!/usr/bin/env bash
# ccache между кусками лежит в релизе "ccache"
set -euo pipefail
cd "$TOP"
mkdir -p out .cc-parts
case $1 in
restore)
    if gh release download ccache -D .cc-parts -p 'ccache.*' 2>/dev/null; then
        cat .cc-parts/ccache.* | zstd -d | tar -x -C out
    else
        echo "Кэша ещё нет"
    fi ;;
save)
    [ -d out/.ccache ] || exit 0
    CCACHE_DIR=$TOP/out/.ccache ccache -c >/dev/null
    tar -C out -c .ccache | zstd -T0 -3 | split -b 1900M -d - .cc-parts/ccache.
    gh release view ccache >/dev/null 2>&1 || gh release create ccache --prerelease --title ccache --notes "служебный"
    for a in $(gh release view ccache --json assets -q '.assets[].name'); do
        gh release delete-asset ccache "$a" -y
    done
    gh release upload ccache .cc-parts/ccache.* ;;
esac
rm -rf .cc-parts
