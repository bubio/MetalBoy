#!/bin/sh
# Universal(arm64 + x86_64)の Release ビルドを ad-hoc 署名し、dist/ に配布 ZIP を作る。
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
cd "$root/MetalBoy"
build="$root/build/package"

"$root/scripts/xcodegen.sh" generate
xcodebuild -quiet -project MetalBoy.xcodeproj -scheme MetalBoy -configuration Release \
    -destination 'generic/platform=macOS' -derivedDataPath "$build" build \
    SYMROOT="$build/Products" OBJROOT="$build/Intermediates" \
    ARCHS='arm64 x86_64' ONLY_ACTIVE_ARCH=NO \
    CODE_SIGN_IDENTITY=- CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO

app="$build/Products/Release/MetalBoy.app"
version=$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/MetalBoy" "$root/dist"
ditto "$app" "$stage/MetalBoy/MetalBoy.app"
cp "$root/README.md" "$root/LICENSE" "$stage/MetalBoy/"

zip="$root/dist/MetalBoy-$version-macos-universal.zip"
rm -f "$zip"
ditto -c -k --keepParent "$stage/MetalBoy" "$zip"
echo "$zip"
