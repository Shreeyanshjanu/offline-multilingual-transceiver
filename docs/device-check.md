# Android device check

On 25 December 2026 a Moto G85 5G running Android 16 was tested over USB. The debug build opened on Talk after setup. The phone used a test callsign with location sharing turned off. No personal coordinates or device serial numbers are needed for reproduction.

## Observations

- **First setup:** Android paused the English download at 45%. The model and tokenizer were transferred from the local release export into app-private storage and checked against the manifest on the phone. Setup continued on relaunch. The new restart control was exercised with a simulated paused tokenizer in the Flutter suite, not a second forced network failure.
- **Relay:** The phone hosted TCP port 7070. Two client connections were made through a temporary ADB forward. A text frame from the first reached the second with the same message ID and content. The [host](../site/media/received.png) and [inbox](../site/media/messages.png) showed the same message. This check used the initial app build, not two physical phones.
- **Updated debug build:** Installed with existing app data preserved. All six selected instrumentation tests passed on both the original and updated builds. The second run took 6.045 s. The push-to-talk check captured 4,480 samples, delivered all 4,480, measured 129 ms to the first frame and decoded once. This short capture checks the audio path, not intelligibility.
- **Offline English:** The phone synthesized each phrase into a temporary WAV using an installed offline voice, then passed PCM to the recognizer. There was one decode per phrase. The test ignores capitalization and terminal punctuation.

![Phone decode timings](media/english-decode.svg)

| Input | Output | Decode time |
| :--- | :--- | ---: |
| fire | Fire. | 63.18 ms |
| wire | Wire? | 62.41 ms |
| live wire | Live wire | 82.94 ms |
| not a fire | Not a fire | 82.87 ms |

These are individual observations from the updated debug build, not averages, word error rates or round-trip times. No claim is made about noisy speech, other languages, audible speaker output, two-phone Wi-Fi range or real emergency use.

## Production model delivery

After device testing, the [Firebase mirror](firebase-hosting.md) went live. From the computer, the English and Hindi models and two tokenizers (329,325,322 bytes) and eight other models (1,580,754,049 bytes) all passed full size and SHA-256 checks against the manifest. The final Firebase-configured ARM64 debug APK was built separately. The phone disconnected before this final build could be installed, so the device checks above cover the earlier build with the local English pack.

## Reproduce

Use a dedicated test phone with USB debugging. Install the English model, tokenizer and offline Android voice first. The instrumentation suite uses the microphone briefly and writes synthetic test data to the app cache. The opt-in destructive task-removal test is not included.

```powershell
flutter pub get
flutter analyze --no-pub lib test
flutter test --no-pub
.\android\gradlew.bat -p android :app:assembleDebug :app:testDebugUnitTest :app:assembleDebugAndroidTest --max-workers=2
adb install -r -t build/app/outputs/apk/debug/app-debug.apk
adb install -r -t build/app/outputs/apk/androidTest/debug/app-debug-androidTest.apk
adb shell am instrument -w -e class "com.sih.voicebridge.connection.BackgroundConnectionDeviceTest,com.sih.voicebridge.pipeline.NativeSttDeviceTest" com.sih.voicebridge.test/androidx.test.runner.AndroidJUnitRunner
adb shell run-as com.sih.voicebridge cat cache/stt_validation_report.json
```

Confirm a fresh report exists: the synthetic test can skip when no installed offline voice is available. To repeat the relay check, start the leader mesh, then run:

```powershell
adb forward tcp:17070 tcp:7070
python tools/background_connection_peer.py --connect 127.0.0.1 --port 17070 --peers 2
```

At the prompt enter `send Radio check`. Compare the sent and received IDs, inspect Messages, enter `quit`, run `adb forward --remove tcp:17070` and disconnect the host. Repeat with separate physical phones before claiming end-to-end Wi-Fi coverage.
