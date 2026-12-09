<p align="center">
  <img src="verification/icon/Default.png" width="180" alt="Minutes app icon">
</p>

<h1 align="center">Minutes</h1>

<p align="center">
  A native macOS app for recording meetings and transcribing them locally.
</p>

## Build

Requires macOS 15 or later, Apple Silicon, and full Xcode with Swift 6 and Icon Composer.

```sh
bash scripts/swift-local.sh test
bash scripts/build-app.sh release
open dist/Minutes.app
```

## Use

1. Press the record key to follow supported apps using the microphone. Until one uses the mic, Minutes captures supported apps playing audio. If the captured track stays silent for ten seconds while another supported app plays audio, Automatic switches to that app. To override this, choose an app under **System Audio** or select **All system audio** in **Settings → Recorder**. You can also import existing audio from the toolbar.
2. Press the same key again to stop and transcribe with speaker labels.
3. Click any word to listen, name speakers, and export Markdown.

Models download automatically on first use. Recordings and transcription stay on your Mac.
