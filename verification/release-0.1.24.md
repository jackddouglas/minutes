# Minutes 0.1.24 (build 25)

Published December 8, 2026 from commit `3cead781b5515a9fa3612f4960e466558e727690`. [GitHub release](https://github.com/jackddouglas/minutes/releases/tag/v0.1.24)

- The serial Swift suite passed with 95 app tests and 38 core tests reported, including eight opt-in skips. The held-arrow regression also passed separately in an AppKit window with 30 notes. All three update-configuration tests passed.
- Apple accepted notarization request `d8f321f4-3fc9-4839-8e4a-c259b74448df`. [Notarization workflow](https://github.com/jackddouglas/minutes/actions/runs/48064972792)
- The stapled app reported version 0.1.24, build 25 and arm64 architecture. Gatekeeper, strict code-signature verification, stapling, and signed microphone and calendar capability checks passed.
- Sparkle verified the archive and feed signatures. The public ZIP, versioned feed and latest feed matched the local release artifacts byte for byte. The public tag resolved to the candidate commit.
- An in-place update from 0.1.23 was not exercised.

| Public asset | SHA-256 |
| --- | --- |
| Minutes-0.1.24-macos-arm64.zip | 482a48fcd1535fbe33da4cd57063343758ab381b2cceb02f26b313a14faad664 |
| appcast.xml | ddf3a630593dcc9b3222a7405e29aed4c37f1577dee4bf0910a166d5d9750b16 |
