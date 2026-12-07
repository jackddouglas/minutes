#!/bin/bash
# Renders the menu bar recorder for alignment measurement.
# Usage: render.sh <output.png> [git-revision]   (default: working tree)
set -euo pipefail
cd "$(dirname "$0")/../.."
out="$1"; rev="${2:-}"
work="$(mktemp -d "${TMPDIR:-/tmp}/minutes-align.XXXXXX")"
src() { if [[ -n "$rev" ]]; then git show "$rev:$1"; else cat "$1"; fi; }
for f in RecordingView RecorderFaceplate RecordingLevels RecordingIndicator InterfaceStyle RecorderPanelPlacement; do
  # The State macro plugin may be unavailable to a bare swiftc; the app aliases it.
  src "Sources/Minutes/$f.swift" | sed "s/@State /@ViewState /" > "$work/$f.swift"
done
xcrun swiftc -emit-library -emit-module -module-name MinutesCore Sources/MinutesCore/*.swift \
  -o "$work/libMinutesCore.dylib" -emit-module-path "$work/MinutesCore.swiftmodule"
cat "$work/RecordingView.swift" verification/recorder-alignment/probe.swift > "$work/Preview.swift"
xcrun swiftc -parse-as-library -I "$work" -L "$work" -lMinutesCore -Xlinker -rpath -Xlinker "$work" \
  "$work"/RecorderFaceplate.swift "$work"/RecordingLevels.swift "$work"/RecordingIndicator.swift \
  "$work"/InterfaceStyle.swift "$work"/RecorderPanelPlacement.swift "$work/Preview.swift" -o "$work/probe"
"$work/probe" "$out"
