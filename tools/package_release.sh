#!/bin/sh
# Build both desktop releases with Godot 4.8 on GNU/Linux.
set -eu
case "${1:-}" in
	''|--windows-only) ;;
	*) echo "Usage: $0 [--windows-only]" >&2; exit 2 ;;
esac
cd "$(dirname "$0")/.."
mkdir -p dist
stage=$(mktemp -d "$PWD/dist/.release.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
game="$stage/Beeautiful"
out="$stage/packages"
checks="$PWD/tests/gameplay.gd"
windows=Beeautiful-Windows-x64.zip

godot --headless --quiet --import --path .
mkdir -p "$game/Licenses" "$out"
cp docs/PLAY.txt "$game/"
cp LICENSE "$game/Licenses/Beeautiful.txt"
source_url=https://raw.githubusercontent.com/godotengine/godot/4.8-stable
curl -fsSL --retry 2 "$source_url/LICENSE.txt" -o "$game/Licenses/Godot.txt"
curl -fsSL --retry 2 "$source_url/COPYRIGHT.txt" -o "$game/Licenses/Godot-Third-Party.txt"

export_and_check() {
	preset=$1
	binary=$2
	shift 2
	echo "Building $preset"
	godot --headless --quiet --path . --export-release "$preset" "$game/$binary"
	# Use the embedded resources, with no project files in the working directory.
	(
		cd "$game"
		godot --headless --fixed-fps 60 --main-pack "$binary" --script "$checks" -- "$@"
	)
}

windows_zip() {
	(cd "$game" && zip -q -9 "$out/$1" Beeautiful.exe PLAY.txt Licenses/*.txt)
}

if [ "${1:-}" = --windows-only ]; then
	second=Beeautiful-Windows-x64-NoMusic.zip
	export_and_check "Windows Desktop (No Music)" Beeautiful.exe --no-music
	windows_zip "$second"
else
	second=Beeautiful-Linux-x86_64.tar.gz
	export_and_check Linux Beeautiful.x86_64
	chmod 755 "$game/Beeautiful.x86_64"
	tar -C "$stage" -czf "$out/$second" Beeautiful/Beeautiful.x86_64 Beeautiful/PLAY.txt Beeautiful/Licenses
	mv "$game/Beeautiful.x86_64" "$out/"
fi
export_and_check "Windows Desktop" Beeautiful.exe
windows_zip "$windows"
mv "$game/Beeautiful.exe" "$out/"
(cd "$out" && sha256sum "$windows" "$second" > SHA256SUMS)
mv "$out"/* dist/
echo "Release packages are in dist/"
