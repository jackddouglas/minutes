# Minutes 0.1.19 (build 20)

Published on 2026-12-02 at commit `bcd8662833d319124907f04c739764d4e54ba3d7`. [GitHub release](https://github.com/jackddouglas/minutes/releases/tag/v0.1.19)

- The serial Swift suites passed with 88 app tests and 35 core tests reported, including six opt-in skips. All three update configuration tests passed.
- The native sidebar and transcript dividers aligned on the same Retina pixel row. Automated tests covered microphone and output reconnection, a fresh delay after reconnection, immediate stopping at zero seconds, and persisted settings. Live call reconnection and in-place Sparkle upgrade from 0.1.18 remain untested.
- Apple accepted notarization request `9530d60a-2f51-4192-8e82-308cc7d1ab62`. [Notarization workflow](https://github.com/jackddouglas/minutes/actions/runs/46881137492)
- The stapled Apple Silicon app passed Gatekeeper and strict code signature verification. Its version, build, public update key, microphone and calendar capabilities passed inspection.
- Sparkle archive and feed signatures verified. The published ZIP, versioned feed and latest download feed matched the verified local files byte for byte.

| Public asset | SHA-256 |
| --- | --- |
| Minutes-0.1.19-macos-arm64.zip | 2f61f0a324616c9737be061a42767916dc449f997947e23a83c0b450bde48e52 |
| appcast.xml | f56b8018215c293e0df8f313218964346758f6a00bf47af6c53a148f7cc69917 |
