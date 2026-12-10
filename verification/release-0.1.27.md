# Minutes 0.1.27 (build 28)

Published December 10, 2026 from commit `33dc80b5d8b8012e40c7073d3c29c629a15580bc`. The public tag resolves to that commit. [GitHub release](https://github.com/jackddouglas/minutes/releases/tag/v0.1.27)

- The serial Swift suite reported 111 app tests and 38 core tests, with nine optional checks skipped. All three update-configuration tests passed.
- Apple accepted notarization request `47fe5b7b-d6bb-4651-b2fe-956da84fa001`. [Notarization workflow](https://github.com/jackddouglas/minutes/actions/runs/48540764909)
- The stapled app passed Gatekeeper, strict code signature, architecture (arm64), version, build, and signed microphone and calendar capability checks.
- Sparkle verified the archive and feed signatures. The published ZIP, versioned feed, and latest feed matched the local artifacts byte for byte. An in-place update from 0.1.26 remains untested.

| Public asset | SHA-256 |
| --- | --- |
| Minutes-0.1.27-macos-arm64.zip | e1f25212bcb97617fb627160c46e3971d76e44cc30f87f6f269b3fcdf5e95456 |
| appcast.xml | f276667e5ab7ba99663163cd7e39c18866033143f16f2d1b6be148a8c776f163 |
