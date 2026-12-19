#!/bin/bash
# Builds LiveContainer's SideStore fork from source, with the patches in SideStorePatches/ applied.
# Usage: build_sidestore.sh <output.ipa>
# Env: SIDESTORE_REF (branch, default LiveContainerSupport), SIDESTORE_COMMIT (exact commit, optional)
set -eo pipefail

OUT="$1"
REF="${SIDESTORE_REF:-LiveContainerSupport}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

rm -rf "$ROOT/sidestore-src"
git clone --quiet --branch "$REF" --depth 1 https://github.com/LiveContainer/SideStore.git "$ROOT/sidestore-src"
cd "$ROOT/sidestore-src"
# build the exact commit the cache key was made from, even if the branch moved meanwhile
if [ -n "$SIDESTORE_COMMIT" ] && [ "$(git rev-parse HEAD)" != "$SIDESTORE_COMMIT" ]; then
    git fetch --quiet --depth 1 origin "$SIDESTORE_COMMIT"
    git checkout --quiet FETCH_HEAD
fi
git submodule update --init --recursive --depth 1
echo "SideStore source: $(git rev-parse HEAD)"

# Patches that no longer apply (upstream changed the same code) are skipped and listed in
# <output>.skipped-patches, instead of failing the source build: the fallback, the prebuilt nightly,
# can be much older than the source. Each applied patch is committed so a failed one is undone alone.
SKIPPED="$OUT.skipped-patches"
: > "$SKIPPED"
apply_patches() { # <repository> <patch folder> <name prefix>
    local patch name
    for patch in "$2"/*.patch; do
        [ -e "$patch" ] || continue
        name="$3$(basename "$patch")"
        echo "Applying $name"
        if git -C "$1" apply --3way --whitespace=nowarn "$patch"; then
            git -C "$1" add -A
            git -C "$1" -c user.name=ci -c user.email=ci@localhost commit --quiet --no-verify --allow-empty -m "$name"
        else
            echo "::warning title=SideStore patch skipped::$name no longer applies to SideStore's source, so this build doesn't have it. Update the patch."
            git -C "$1" reset --quiet --hard HEAD
            git -C "$1" clean -fdq
            echo "$name" >> "$SKIPPED"
        fi
    done
}
apply_patches . "$ROOT/SideStorePatches" ""
# patches for SideSign, the signing library SideStore builds from its Dependencies/SideSign submodule
apply_patches Dependencies/SideSign "$ROOT/SideStorePatches/SideSign" "SideSign/"

# Same binary artifacts SideStore's own CI pre-fetches for Swift Package Manager
# (SwiftPM still checks them against the checksums in the package manifests).
ART="$HOME/Library/Caches/org.swift.swiftpm/artifacts"
mkdir -p "$ART"
OPENSSL="$ART/https___github_com_krzyzanowskim_OpenSSL_releases_download_3_6_2000_OpenSSL_xcframework_zip"
[ -f "$OPENSSL" ] || curl -fsSL https://github.com/krzyzanowskim/OpenSSL/releases/download/3.6.2000/OpenSSL.xcframework.zip -o "$OPENSSL"
UNICORN="$ART/https___github_com_mahee96_unicorn_releases_download_2_1_4_multiarch_Unicorn_xcframework_zip"
[ -f "$UNICORN" ] || curl -fsSL https://github.com/mahee96/unicorn/releases/download/2.1.4-multiarch/Unicorn.xcframework.zip -o "$UNICORN"

rm -rf AltStore/Resources/Icons.xcassets/Modern/*
mkdir -p build/logs
NSUnbufferedIO=YES make -B build 2>&1 | tee build/logs/build.log | xcpretty
make fakesign
make ipa
cp SideStore.ipa "$OUT"
echo "Built $OUT"
