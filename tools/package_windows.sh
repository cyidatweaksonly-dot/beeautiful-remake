#!/bin/sh
# Run with the Godot 4.8 Windows x86_64 export templates installed.
set -eu
cd "$(dirname "$0")/.."

mkdir -p dist
stage=$(mktemp -d "$PWD/dist/.windows.XXXXXXXX")
checks="$PWD/tests/gameplay.gd"
trap 'rm -rf "$stage"' EXIT
godot --headless --import --path .

mkdir "$stage/Licenses"
cp docs/PLAY.txt "$stage/"
cp LICENSE "$stage/Licenses/Beeautiful.txt"
source_url=https://raw.githubusercontent.com/godotengine/godot/4.8-stable
curl -fsSL --retry 2 "$source_url/LICENSE.txt" -o "$stage/Licenses/Godot.txt"
curl -fsSL --retry 2 "$source_url/COPYRIGHT.txt" -o "$stage/Licenses/Godot-Third-Party.txt"

package() {
	godot --headless --path . --export-release "$1" "$stage/Beeautiful.exe"
	(
		cd "$stage"
		archive=$2
		shift 2
		# Run the checks against the game data inside the exported executable.
		godot --headless --fixed-fps 60 --main-pack Beeautiful.exe --script "$checks" -- "$@"
		zip -q -9 "$archive" Beeautiful.exe PLAY.txt Licenses/*.txt
	)
}

# Keep the full game's standalone executable alongside the two ZIPs.
package "Windows Desktop (No Music)" Beeautiful-Windows-x64-NoMusic.zip --no-music
package "Windows Desktop" Beeautiful-Windows-x64.zip
mv "$stage/Beeautiful.exe" "$stage"/*.zip dist/
echo "Windows playtest packages are in dist/"
