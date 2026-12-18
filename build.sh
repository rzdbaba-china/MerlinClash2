#!/usr/bin/env bash
# MerlinClash2 打包脚本
# 用法: bash build.sh                 # 构建全部架构
#       bash build.sh arm32           # 只构建指定架构（arm32/arm64/arm380/arm384，可多个）
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$DIR"

for dir in package package_history; do
    if [ ! -d "$dir" ]; then
        mkdir -p "$dir"
        touch "$dir/md5sum"
    fi
done

version="$(tr -d '[:space:]' < "$DIR/merlinclash/version")"
if [ -z "$version" ]; then
    echo "$DIR/merlinclash/version is empty!" >&2
    exit 1
fi

ALL_TYPES=(32 64 384 380)
if [ "$#" -gt 0 ]; then
    types=()
    for arg in "$@"; do
        case "$arg" in
            arm32)  types+=(32)  ;;
            arm64)  types+=(64)  ;;
            arm380) types+=(380) ;;
            arm384) types+=(384) ;;
            *) echo "unknown target: $arg (use arm32|arm64|arm380|arm384)" >&2; exit 1 ;;
        esac
    done
else
    types=("${ALL_TYPES[@]}")
fi

tmpDIR="$DIR/_tmp"
cleanup() { rm -rf "$tmpDIR"; }
trap cleanup EXIT

update_md5() {
    local file="$1" md5file="$2"
    { grep -v " ${file##*/}\$" "$md5file" || true; } > "$md5file.tmp"
    echo "$(md5sum "$file" | awk '{print $1}') ${file##*/}" >> "$md5file.tmp"
    sort -k2 "$md5file.tmp" > "$md5file"
    rm -f "$md5file.tmp"
}

for bintype in "${types[@]}"; do
    rm -rf "$tmpDIR"
    mkdir -p "$tmpDIR"
    cp -rf "$DIR/merlinclash" "$tmpDIR/"
    cd "$tmpDIR/merlinclash"

    find . -maxdepth 1 -name 'bin*' -type d ! -name "bin${bintype}" -exec rm -rf {} +
    find . -maxdepth 1 -name '.valid_*' -type f ! -name ".valid_${bintype}" -delete
    mv ".valid_${bintype}" .valid

    fileName="$DIR/package/MC2_ARM${bintype}.tar.gz"
    versionName="$DIR/package_history/MC2_${version}_ARM${bintype}.tar.gz"
    tar czf "$fileName" -C "$tmpDIR" merlinclash
    cp -f "$fileName" "$versionName"
    update_md5 "$fileName" "$DIR/package/md5sum"
    update_md5 "$versionName" "$DIR/package_history/md5sum"
    echo "built: package/MC2_ARM${bintype}.tar.gz ($(du -h "$fileName" | cut -f1))"
    cd "$DIR"
done

rm -rf "$tmpDIR"

cd "$DIR/package"
md5sum -c --quiet md5sum
echo "all md5 checks OK (version $version)"
