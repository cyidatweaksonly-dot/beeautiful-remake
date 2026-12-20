#!/bin/sh
# Keep the Windows-only workflow, including its optional effects-only edition.
exec "$(dirname "$0")/package_release.sh" --windows-only
