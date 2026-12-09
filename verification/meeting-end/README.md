# Meeting-end signal probe

The probe samples the selected application's Core Audio input and output activity every half second. It includes helpers whose executable is inside the app bundle and prints only state changes. It reads no audio samples. Output activity means an open output stream and can stay active through silence. The probe observes the entire browser, including other tabs.

Build on macOS 15 or later and run from a terminal in the desktop session:

```sh
MACOSX_DEPLOYMENT_TARGET=15.0 swiftc verification/meeting-end/probe.swift -o /tmp/minutes-meeting-end-probe
/tmp/minutes-meeting-end-probe /Applications/Helium.app 300
```

In a private call, note the local time at join, mute, unmute, leave, and rejoin. Hold mute and the post-leave state for at least 35 seconds to exercise a proposed 30-second reminder. Leave the browser tab open. A missing process or failed read is a distinct observation from an inactive input stream.

## Controls observed on 2026-11-21

- A temporary native app started and stopped a silent output stream twice. Both transitions appeared in the trace, and input stayed inactive.
- A local page in an isolated Chrome profile acquired a real microphone track. Disabling the track for seven seconds and enabling it again left the input flag active. Stopping the track cleared the flag within one sampling interval of the logged action (to one-second timestamp precision). Reacquiring and stopping the track produced a second active/inactive cycle. The page did not record or send audio. This exercised browser media APIs independently of Meet.

## Google Meet in Helium

The operator exercised a private call with a mute/unmute interval, then left the call with the tab open and confirmed completion. The observation began with both streams active. Individual join and mute clicks were not timestamped. Core Audio reported only these changes:

```text
14:41:19  input=true output=true processes=3
14:42:56  input=false output=true processes=3
14:42:57  input=false output=false processes=3
```

Both streams stayed inactive for more than 35 seconds after leave. A 30-second grace period beginning when both became inactive would have expired around 14:43:27. No reminder was delivered. This single run supports trying the transition for Helium with Meet. It does not establish behavior during device changes, concurrent media tabs, Meet reconnects, or calls in other apps.

## FaceTime and release timing

With automatic stop enabled on the five-second prototype, FaceTime and its conferencing helper reported both streams inactive at 15:24:15. Minutes finalized the recording at 15:24:20 and saved two transcript utterances at 15:24:22.

Version 0.1.17 keeps the five-second reminder and starts automatic stop on the first inactive sample after observing input. Tests cover both timings, including resumed streams and missing samples. The immediate-stop change has not been timed in a live call.

## Google Meet in Safari, December 9, 2026

In a new private, invitee-free Google Meet, the camera was off and the Mac's real microphone was on. A separate probe sampled Core Audio process flags for Safari and its WebKit helper. The probe collected no audio, meeting URL or participant information.

| Meet state | Safari input active | Safari output active |
| --- | --- | --- |
| Pre-join, mic enabled after device initialization | Yes | Yes |
| Joined, mic enabled | Yes | Yes |
| Muted using Meet's microphone button, four samples over about ten seconds | Yes | Yes |
| Unmuted | Yes | Yes |
| Left with the tab open on the Rejoin screen, four samples from the first post-leave observation through nine seconds later | No | Yes |

Mic release distinguished mute from leave in this run. It also matters that pre-join used the mic: opening and dismissing a lobby can resemble a short meeting. Core Audio identifies Safari at app scope. It exposes neither the tab's origin nor Meet's leave event. One run does not establish behavior for device changes, other sites, or simultaneous tabs. With automatic stop enabled for Safari, the recorder now counts from mic release even while output stays open. Reopening the mic cancels the countdown.

## Private call comparison, December 9, 2026

Each live call used a real microphone, camera off, with one participant. The mute and leave actions used the app's own controls. The observer sampled the selected app and its helpers. These checks measured the signal available to Minutes. They did not start a Minutes recording or measure when a recording file was finalized.

| Call | Mic during mute | After unmute | After leaving with app open |
| --- | --- | --- | --- |
| Google Meet in Safari (run above) | Active for about 10 s | Active | Inactive. Output still active at 9 s. |
| Google Meet in Helium | Active for 35 s | Active | Inactive. Output was initially active, then closed within the 35 s observation. |
| Native FaceTime, private link | Active across 12 samples, about 20 s | Active | Inactive on first post-leave sample. Output closed later. |
| Native WhatsApp, private voice link | Active for 35 s | Active | Input first observed inactive about 1.5 s after Leave, output about 4.9 s after Leave. |

Two additional localhost controls used isolated Chrome and Firefox profiles with a real audio track. Disabling the track for 35 seconds left app input active in both browsers. Re-enabling it showed active input, and stopping the track cleared input. These pages used no conferencing service and sent no audio. Chrome and Firefox Google Meet call controls remain unverified.

The live observations cover solo calls on this Mac. App-wide microphone activity cannot distinguish leaving one tab from another tab retaining the mic, or a hang-up from a device change that releases input. Signal and Discord have not been verified in private live calls.

## Current recorder behavior

All selected call apps use the same rule. Once Minutes observes the app using the microphone, releasing it or quitting starts the configured auto-stop delay. Reacquiring the mic cancels the countdown. With auto-stop off, the same release triggers a reminder after five seconds. All-system and microphone-only recordings stop manually.
