#!/bin/bash
# Renders recording bar layouts side by side. Usage: render.sh <output.png>
set -euo pipefail
cd "$(dirname "$0")/../.."
out="$1"
work="$(mktemp -d "${TMPDIR:-/tmp}/minutes-bar.XXXXXX")"
for f in RecordingView RecorderFaceplate RecordingLevels RecordingIndicator InterfaceStyle RecorderPanelPlacement; do
  # The State macro plugin may be unavailable to a bare swiftc; the app aliases it.
  sed "s/@State /@ViewState /" "Sources/Minutes/$f.swift" > "$work/$f.swift"
done
xcrun swiftc -emit-library -emit-module -module-name MinutesCore Sources/MinutesCore/*.swift \
  -o "$work/libMinutesCore.dylib" -emit-module-path "$work/MinutesCore.swiftmodule"
# Glass does not render offscreen: stand in a flat capsule of similar tone.
sed 's/content.glassEffect(.regular, in: Capsule())/content.background(Color(white: 0.21), in: Capsule()).overlay { Capsule().strokeBorder(.white.opacity(0.12), lineWidth: 0.5) }/' \
  "$work/RecordingIndicator.swift" | cat - verification/recording-bar/probe.swift > "$work/Preview.swift"
xcrun swiftc -parse-as-library -I "$work" -L "$work" -lMinutesCore -Xlinker -rpath -Xlinker "$work" \
  "$work"/RecordingView.swift "$work"/RecorderFaceplate.swift "$work"/RecordingLevels.swift \
  "$work"/InterfaceStyle.swift "$work"/RecorderPanelPlacement.swift "$work/Preview.swift" -o "$work/probe"
"$work/probe" "$out"
