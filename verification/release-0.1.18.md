# Minutes 0.1.18 (build 19)

Published on 2026-12-01. The release tag points to `93f28243a1cf1a2975ced17bbc0598401464abe7`. [GitHub release](https://github.com/jackddouglas/minutes/releases/tag/v0.1.18)

- The serial Swift suites passed with 87 app tests and 35 core tests reported, including six opt-in skips. All three update configuration tests passed.
- Apple accepted notarization request `095a465b-5265-406e-a784-5148522668df`. [Notarization workflow](https://github.com/jackddouglas/minutes/actions/runs/46694891381)
- The stapled Apple Silicon app passed strict signature verification and Gatekeeper assessment. The version, build number, Sparkle public key, and signed microphone and calendar capabilities matched the release configuration.
- The Sparkle archive and feed signatures verified. The public ZIP, versioned feed, and latest update feed matched the verified local files byte for byte.
- An in-place Sparkle update and relaunch from 0.1.17 remains untested.

| Public asset | SHA-256 |
| --- | --- |
| Minutes-0.1.18-macos-arm64.zip | 92762f27e86f809e87fc2728baf44c13f08865f852ce50c4ab649a024fe817e3 |
| appcast.xml | ea74190281de7f559e7a35497cfd151299e131646fc5e5664a41410a4caac724 |
