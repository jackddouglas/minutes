# Minutes 0.1.21 (build 22)

Published December 4, 2026 from commit `80ec87dd704fe2730820a1947c772090d81b3c7d`. [GitHub release](https://github.com/jackddouglas/minutes/releases/tag/v0.1.21)

- The serial Swift suite reported 89 app tests and 38 core tests, with six opt-in tests skipped. All three update-configuration tests passed.
- Apple accepted notarization request `1553c00b-a082-4ea9-a435-21bf1575f66b`. [Notarization workflow](https://github.com/jackddouglas/minutes/actions/runs/47311953871)
- The downloaded arm64 app reported version 0.1.21 and build 22. Stapling, Gatekeeper, strict signature verification, and microphone and calendar capability checks passed.
- The app's Sparkle key matched the signing account. Both the ZIP and feed signatures verified. The public ZIP, versioned feed, and latest feed matched the verified local artifacts byte for byte.
- An in-place Sparkle upgrade from 0.1.20 and physical trackpad momentum remain untested.

| Public asset | SHA-256 |
| --- | --- |
| Minutes-0.1.21-macos-arm64.zip | 46d8b992a9956c36b3ba066ade426a6b879549f779ea434d89a6e85264cd860a |
| appcast.xml | 3dc01b3e85a1283983708c80df757b25d94492430980c87d86dad3e3bcf67417 |
