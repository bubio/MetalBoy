#!/bin/sh
# Apple シリコン(arm64) / Intel(x86_64) それぞれの Release ビルドを ad-hoc 署名し、dist/ に配布 ZIP を 1 つずつ作る。
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
cd "$root/MetalBoy"

stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
mkdir -p "$root/dist"

"$root/scripts/xcodegen.sh" generate
for label in apple_silicon intel; do
    case $label in
        apple_silicon) arch=arm64 ;;
        intel) arch=x86_64 ;;
    esac
    build="$root/build/package/$label"
    xcodebuild -quiet -project MetalBoy.xcodeproj -scheme MetalBoy -configuration Release \
        -destination 'generic/platform=macOS' -derivedDataPath "$build" build \
        SYMROOT="$build/Products" OBJROOT="$build/Intermediates" \
        ARCHS="$arch" ONLY_ACTIVE_ARCH=NO \
        CODE_SIGN_IDENTITY=- CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO

    app="$build/Products/Release/MetalBoy.app"
    version=$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")
    mkdir -p "$stage/$label/MetalBoy"
    ditto "$app" "$stage/$label/MetalBoy/MetalBoy.app"
    cp "$root/README.md" "$root/LICENSE" "$stage/$label/MetalBoy/"

    zip="$root/dist/MetalBoy-$version-macos-$label.zip"
    rm -f "$zip"
    ditto -c -k --keepParent "$stage/$label/MetalBoy" "$zip"
    echo "$zip"
done
