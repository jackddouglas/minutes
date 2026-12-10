# Minutes 0.1.28 (build 29)

Published December 10, 2026. The tag resolves to candidate commit `03b4e640ab50af1b528f01bffdd487b0d8fc64e2`. [GitHub release](https://github.com/jackddouglas/minutes/releases/tag/v0.1.28)

- The serial Swift suite reported 111 app tests and 38 core tests, with nine optional checks skipped. All three update-configuration tests passed.
- GitHub reported a hosted arm64 runner capacity shortage. The notarization workflow ran on a temporary macOS 26 Intel runner branch using the original signed arm64 archive. Apple accepted request `007782df-0c44-475d-8fad-6b23019b65a3`. [Notarization workflow](https://github.com/jackddouglas/minutes/actions/runs/48612099753)
- The stapled app passed Gatekeeper, strict code signature, arm64 architecture, version, build, and signed microphone and calendar capability checks.
- Sparkle verified the archive and feed signatures. Public downloads of the ZIP, versioned feed, and latest feed matched the local artifacts byte for byte. An in-place update from 0.1.27 remains untested.

| Public asset | SHA-256 |
| --- | --- |
| Minutes-0.1.28-macos-arm64.zip | 95727c9e3b50a4cfd16eb22ffb50eb14a3f10073e684fb48b526268c752f84f7 |
| appcast.xml | 7ec57d7950c8be71d3288147363ff8166c7c0aa088f240a0aea1eb9982f8d8e8 |
