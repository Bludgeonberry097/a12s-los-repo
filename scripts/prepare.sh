#!/usr/bin/env bash
# Синк исходников + наши изменения. Запускать из корня этой репы.
set -euo pipefail
REPO_DIR=$(pwd)
TOP=${TOP:-$HOME/a12s-build}
mkdir -p "$TOP" && cd "$TOP"

[ -d .repo ] || repo init -u https://github.com/LineageOS/android.git -b lineage-24.0 --git-lfs --no-clone-bundle ${REPO_INIT_ARGS:-}

rm -rf .repo/local_manifests && mkdir -p .repo/local_manifests
cp "$REPO_DIR"/manifests/a12s.xml "$REPO_DIR"/manifests/blueos.xml .repo/local_manifests/
[ "${GAPPS:-false}" = true ] && cp "$REPO_DIR"/manifests/gapps.xml .repo/local_manifests/
if [ -n "${KERNEL_REPO:-}" ]; then
    sed -i "s|a12s-dev/android_kernel_samsung_exynos850|$KERNEL_REPO|" .repo/local_manifests/a12s.xml
fi

# убрать прошлые правки, иначе sync споткнётся
for p in device/samsung/a12s-common; do
    [ -d "$p" ] && git -C "$p" reset -q --hard
done
repo sync -c -j8 -d --force-sync --no-tags --no-clone-bundle

# BlueOS: закрепить патчимые проекты на ревизиях, под которые сделаны патчи
if [ "${PINNED:-true}" = true ]; then
    cp vendor/blueos/manifests/blueos-pinned.xml .repo/local_manifests/
    repo sync -c -j8 -d --force-sync --no-tags --no-clone-bundle
fi

# NFC: вместо самсунговского HAL ставим NXP
COMMON=device/samsung/a12s-common
rm -rf vendor/extra && mkdir -p vendor/extra
cp -r "$REPO_DIR"/nfc vendor/extra/
grep -q 'android.hardware.nfc-service.sec' $COMMON/common.mk || { echo "common.mk изменился, проверь NFC"; exit 1; }
sed -i '/android\.hardware\.nfc-service\.sec/d' $COMMON/common.mk
cat >> $COMMON/BoardConfigCommon.mk <<'MK'

# NFC NXP
BUILD_BROKEN_ELF_PREBUILT_PRODUCT_COPY_FILES := true
DEVICE_MANIFEST_FILE += vendor/extra/nfc/vintf/nxp.android.hardware.nfc@1.2-service.xml
MK

# sepolicy: добавляем только то, чего ещё нигде нет
add_ctx() { # файл, ключ, тип
    grep -rqsF -- "$2" system/sepolicy/vendor system/sepolicy/private device/samsung_slsi/sepolicy \
        device/lineage/sepolicy hardware/samsung $COMMON/sepolicy \
        || printf '%s    u:object_r:%s:s0\n' "$2" "$3" >> $COMMON/sepolicy/vendor/$1
}
add_ctx file_contexts '/dev/pn547' nfc_device
add_ctx file_contexts '/(vendor|system/vendor)/bin/hw/nxp\.android\.hardware\.nfc@1\.2-service' hal_nfc_default_exec
add_ctx hwservice_contexts 'vendor.samsung.hardware.nfc::ISehNfc' hal_nfc_hwservice

echo '$(call inherit-product, vendor/extra/nfc/nfc.mk)' > vendor/extra/product.mk
echo '$(call inherit-product, vendor/blueos/config/blueos.mk)' >> vendor/extra/product.mk

# блюр
if [ "${BLUR:-false}" = false ]; then
    sed -i 's/ro.surface_flinger.supports_background_blur=1/ro.surface_flinger.supports_background_blur=0/' $COMMON/vendor.prop
fi
