# Automatic audio source verification

Tested December 9, 2026 on macOS 27.0.1 with the built-in MacBook Pro microphone and stereo speakers at 48 kHz. The signed debug app was operated through its normal recorder and settings controls. The final executable SHA-256 was `4b8243e72bc1c18e821357793ce5d0a967512376a37090f857d2cc9a6fb8fc49`.

## Live capture

Two disposable browser profiles opened a localhost page. Chrome generated a 440 Hz tone and Helium generated an 880 Hz tone. The page could open and release a real microphone track independently of playback. A separate `afplay` process played synthetic speech mixed with a 1320 Hz marker. After each recording, the saved system CAF was decoded to mono and measured in one-second Hann-windowed FFTs. Only the unsupported-player test used the broad system tap.

| Scenario | Observed result |
| --- | --- |
| Start before supported apps play audio | The recorder started on Automatic. Starting both tones added both browsers. Their names appeared beside the meter. |
| Follow the mic | With both browsers playing, opening Chrome’s mic narrowed the saved track to 440 Hz. The 880 Hz tone continued playing outside the tap. |
| Automatic handoff | Chrome kept its mic open and stopped playback. After roughly ten seconds of silence the saved track switched to 880 Hz. In compact layout the menu changed directly from Google Chrome to Helium. |
| Additional mic user | Helium held the mic while Chrome reopened its own mic and resumed playback. The compact recorder showed both browsers. Both tones measured about −29 dBFS in the final two complete seconds. |
| Manual pin | Clicking Google Chrome in the running recorder excluded Helium and the unsupported player. After Chrome went silent the recorder offered “Silent · Switch to Helium.” Clicking it changed the saved track to 880 Hz. Choosing Automatic from the source menu resumed mic-following. |
| Reconnect and call end | With the five-second stop delay selected, a two-second interruption followed by renewed input kept the recording active. The final disconnect stopped recording and started transcription. |
| All system audio | The setting persisted over quit and relaunch. The saved track contained both Chrome and the unsupported player. The remote transcript contained the synthetic phrase “silver lantern.” The app exported Markdown. |
| FaceTime discovery | Launching FaceTime made it appear in supported-app discovery. The activity probe identified two matching Core Audio processes. No call was placed. |
| Calendar browser priority | A temporary test drove the production calendar-join method using a local URL. Preparing the event left the choice on Automatic. Joining opened the page in the selected Firefox instance (HTTP 200) and set Firefox as the source. A manual override and returning to Automatic both passed. |

## Regression and limits

The live check exposed a recorder accessibility bug. The System Audio meter hid its interactive children while recording. The fix keeps those children accessible. The rebuilt app exposed the live source picker and warning button, both of which were operated through macOS accessibility.

All 99 app tests and 38 core tests passed with all opt-ins enabled across the final full-suite run, including real model load/unload, local ASR, diarization, recovery, scrolling and paired import. The three Python update-configuration tests passed. The debug packaging script performed deep signature verification.

The first recording attempt encountered the macOS system-audio permission prompt and yielded only a microphone track. The verified routing runs took place after permission was granted. Third-party conference services, calls with another person, and switching physical outputs at different sample rates were outside the live checks. This Mac exposed one physical output.
