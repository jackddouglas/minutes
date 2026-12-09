# Minutes 0.1.26 (build 27)

Published December 9, 2026 from commit `e4962d0f301bfdbd7d87660ec57b3f3de0f37d32`. The public tag resolves to that commit. [GitHub release](https://github.com/jackddouglas/minutes/releases/tag/v0.1.26)

- The serial Swift suite reported 99 app tests and 38 core tests, with eight optional checks skipped. All three update-configuration tests passed.
- Apple accepted notarization request `d4058834-2b41-4ab2-ae66-577d5656aaa7`. [Notarization workflow](https://github.com/jackddouglas/minutes/actions/runs/48414497888)
- The stapled app passed Gatekeeper, strict code signature, architecture (arm64), version, build, and signed microphone and calendar capability checks.
- Sparkle verified the archive and feed signatures. The published ZIP, versioned feed, and latest feed matched the local artifacts byte for byte. An in-place update from 0.1.25 remains untested.

| Public asset | SHA-256 |
| --- | --- |
| Minutes-0.1.26-macos-arm64.zip | 362597aee2f079765374505587cc6721b9ef72a3dbc667ef0798ea2d39fa7195 |
| appcast.xml | ca4bc2447abea84dc1bb665b421b8e01be633a156744b520b313529a95b1bb2b |
