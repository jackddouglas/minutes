# Minutes 0.1.23 (build 24)

Published December 7, 2026 from commit `dcb4de186162a493390858fcc97f9533098994bd`. [GitHub release](https://github.com/jackddouglas/minutes/releases/tag/v0.1.23)

- The serial Swift suite passed with 94 app cases and 38 core cases reported, including seven opt-in skips. SwiftPM nested sandboxing was disabled for compilation; the freshly built test binaries were run outside the execution sandbox using `--skip-build` after sandboxed playback tests failed. All three update-configuration tests passed.
- The optimized release binary was built with SwiftPM nested sandboxing disabled, then packaged and Developer ID signed outside the execution sandbox using the existing build script's packaging steps.
- Apple accepted notarization request `95069fb4-9329-4c96-9f3a-5158252a81ec`. [Notarization workflow](https://github.com/jackddouglas/minutes/actions/runs/47934308154)
- The notarized arm64 app reported version 0.1.23 and build 24. Stapling, Gatekeeper, strict signature verification, and microphone and calendar capability checks passed.
- Sparkle verified the ZIP and appcast signatures. The public ZIP, versioned feed, and latest feed matched the verified local artifacts byte for byte. The release tag points to the candidate commit.
- An in-place update from 0.1.22 and physical keyboard interaction with recording notes were not independently exercised during release verification.

| Public asset | SHA-256 |
| --- | --- |
| Minutes-0.1.23-macos-arm64.zip | ff8ab7960665d9ec9f4f589605544504de31a3320b20789caac4500141151917 |
| appcast.xml | 08e7631265307f4fb1ff056c44dc7521cbee8e325cffb3ae56fe753a33908b32 |
