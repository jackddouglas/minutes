# Minutes 0.1.20 (build 21)

Published December 3, 2026. The release tag points to `cd1cc86fec06e756e0f8b15cfdbb4123f7589ce9`. [GitHub release](https://github.com/jackddouglas/minutes/releases/tag/v0.1.20)

- The serial Swift suite passed (88 app tests and 36 core tests reported, including six opt-in skips). All three release configuration tests passed.
- Apple accepted notarization request `50b82c3e-81cc-40e0-a531-eedc847c1914`. [Notarization workflow](https://github.com/jackddouglas/minutes/actions/runs/47110829485)
- The stapled arm64 app passed Gatekeeper, strict code-signature verification, and microphone and calendar entitlement checks. Its bundle reports version 0.1.20 and build 21.
- The Sparkle key matched the app, and the archive and feed signatures verified. The public ZIP, versioned feed, and latest feed matched the locally verified files byte for byte.
- Manual checks of consecutive live recordings, the clipboard shortcut, and an in-place Sparkle update from 0.1.19 remain untested.

| Public asset | SHA-256 |
| --- | --- |
| Minutes-0.1.20-macos-arm64.zip | 48b6b4fbaf7b91296bfe5141ca2ac202ddc6e94681e5f377dbb7ddec9a385966 |
| appcast.xml | 49fc7b2306669cd16a426c77282281b36e138e2c14ef2e9afc3b5bba8417a1f8 |
