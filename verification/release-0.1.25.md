# Minutes 0.1.25 (build 26)

Published December 9, 2026 from commit `ab5ec3b9693a4f9f6dc3d9519ad2b62a6bd02b82`. [GitHub release](https://github.com/jackddouglas/minutes/releases/tag/v0.1.25)

- The serial Swift suite reported 99 app tests and 38 core tests with eight opt-in skips. All three update-configuration tests passed. The compact layout also passed 19 focused recorder tests and was inspected in the running app.
- Apple accepted notarization request `668499a8-5ce8-4aba-8763-bb391d1f9bc6`. [Notarization workflow](https://github.com/jackddouglas/minutes/actions/runs/48346890476)
- The stapled app reported version 0.1.25, build 26 and arm64 architecture. Gatekeeper, strict code-signature verification, stapling, and signed microphone and calendar capability checks passed.
- Sparkle verified the archive and feed signatures. The public ZIP, versioned feed and latest feed matched the local artifacts byte for byte. The public tag resolved to the candidate commit.
- An in-place Sparkle update from 0.1.24 remains untested.

| Public asset | SHA-256 |
| --- | --- |
| Minutes-0.1.25-macos-arm64.zip | d049047133a35c218c3e0d31cf026d35756279908c0a2499feed64d40fe62516 |
| appcast.xml | 48b8c594710e09905749804a4c51d3bab45bace301efcd16c7e32f7038499888 |
