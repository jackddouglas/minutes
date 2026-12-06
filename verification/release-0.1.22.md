# Minutes 0.1.22 (build 23)

Published December 6, 2026 from commit `cc04f99e84d7e35905798d96f55797acd43e582c`. [GitHub release](https://github.com/jackddouglas/minutes/releases/tag/v0.1.22)

- The serial Swift suite passed with 91 app cases and 38 core cases reported. Seven opt-in cases were skipped in that run, and the synthetic transcript scroll regression passed when enabled separately. All three update-configuration tests passed.
- Apple accepted notarization request `5d9fcdfd-5629-4c46-9364-6da519d17053`. [Notarization workflow](https://github.com/jackddouglas/minutes/actions/runs/47706009985)
- The notarized arm64 app reported version 0.1.22 and build 23. Stapling, Gatekeeper, strict signature verification, and microphone and calendar capability checks passed.
- Sparkle verified the ZIP and appcast signatures. The public ZIP, versioned feed, and latest feed matched the verified local artifacts byte for byte.
- An in-place update from 0.1.21 and physical trackpad momentum are untested.

| Public asset | SHA-256 |
| --- | --- |
| Minutes-0.1.22-macos-arm64.zip | 00c67ee748316b3345b77a42046422ccf02622f4593c330a7adfd3ea8c3434ce |
| appcast.xml | 3dee8ebfdeea3b1453a9e1a531edca2ac5bfbf53d7f47e3f6b8861859c85873a |
