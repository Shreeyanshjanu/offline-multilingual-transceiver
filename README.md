<p align="center">
  <a href="https://shreeyanshjanu.github.io/offline-multilingual-transceiver/"><img width="100%" src="docs/media/itantra.svg" alt="iTantra: Push to talk. Even offline. Open the interactive site."></a>
</p>
<p align="center">
  <a href="https://shreeyanshjanu.github.io/offline-multilingual-transceiver/#how"><strong>Interactive demo</strong></a> &nbsp; · &nbsp;
  <a href="https://shreeyanshjanu.github.io/offline-multilingual-transceiver/#languages"><strong>Pack calculator</strong></a> &nbsp; · &nbsp;
  <a href="#quick-start">Quick start</a> &nbsp; · &nbsp; <a href="#device-tests">Device tests</a> &nbsp; · &nbsp;
  <a href="docs/firebase-hosting.md">Firebase setup</a>
</p>
<p align="center">
  <a href="lib/app/ui/"><img alt="Flutter UI" src="https://img.shields.io/badge/Flutter-UI-172629?style=flat-square&amp;logo=flutter&amp;logoColor=54C5F8"></a>
  <a href="lib/app/services/"><img alt="Dart services" src="https://img.shields.io/badge/Dart-services-172629?style=flat-square&amp;logo=dart&amp;logoColor=71CBFD"></a>
  <a href="android/app/src/main/kotlin/com/sih/voicebridge/"><img alt="Kotlin native bridge" src="https://img.shields.io/badge/Kotlin-native-172629?style=flat-square&amp;logo=kotlin&amp;logoColor=C19BFF"></a>
  <a href="android/app/build.gradle"><img alt="Android API 24 or newer" src="https://img.shields.io/badge/Android-API%2024%2B-172629?style=flat-square&amp;logo=android&amp;logoColor=88F6A3"></a>
  <a href="docs/firebase-hosting.md"><img alt="Firebase Hosting" src="https://img.shields.io/badge/Firebase-Hosting-172629?style=flat-square&amp;logo=firebase&amp;logoColor=FFCA28"></a>
</p>

# iTantra

iTantra turns Android phones on the same Wi-Fi network or hotspot into a push-to-talk group. Speak into one phone and the others receive **text, not recorded audio**. They can display the message or read it aloud with a locally installed voice.

Built for the Smart India Hackathon. After the initial model download, local dispatch works without internet. The app recognizes speech in ten languages; it does **not** translate between them.

## Inside the app

<p align="center">
  <a href="site/media/talk.png"><img width="29%" src="site/media/talk.png" alt="Talk: select a network role and hold to speak"></a> &nbsp;
  <a href="site/media/received.png"><img width="29%" src="site/media/received.png" alt="Receive: radio check from Base"></a> &nbsp;
  <a href="site/media/messages.png"><img width="29%" src="site/media/messages.png" alt="Messages: the same dispatch in the inbox"></a>
</p>
<p align="center"><strong>Talk &nbsp; / &nbsp; Receive &nbsp; / &nbsp; Messages</strong><br>Tap a phone to open its full capture.</p>

## Quick start

Install [Flutter](https://docs.flutter.dev/get-started/install), the Android SDK, platform tools and a compatible JDK. Connect an Android 7.0 or newer phone with USB debugging enabled. For app-only work, see the lightweight clone option before fetching the model repository.

<details>
<summary><strong>Skip the large Git LFS files in PowerShell</strong></summary>

Set `$env:GIT_LFS_SKIP_SMUDGE = '1'` before cloning. After cloning run `Remove-Item Env:GIT_LFS_SKIP_SMUDGE`. Run `git lfs pull` later if you want to build a model mirror. The APK includes manifests, not the ONNX weights.

</details>

```sh
git clone https://github.com/Shreeyanshjanu/offline-multilingual-transceiver.git
cd offline-multilingual-transceiver
flutter doctor
flutter pub get
flutter devices
flutter run
```

1. **Prepare both phones.** Allow microphone access, choose one or two languages and tap **Download & Continue**. Set a callsign and role. Turn off location sharing unless you want coordinates attached.
2. **Start the host.** Connect both phones to a trusted Wi-Fi network or hotspot. On the first phone choose **Host Mesh** and **Start Leader Mesh**.
3. **Join the group.** On the second phone select **Join Squad** and connect to the host on TCP port `7070`. A listening host still needs a peer.
4. **Send a radio check.** Hold the green button, wait for the listening state, speak and release. Check **Messages** on the other phone. Typed dispatches also work.

> [!IMPORTANT]
> Messages use plain TCP. Use a trusted network. SOS sends a group message, not a call to emergency services. This prototype is not a replacement for an emergency radio.

## Message flow

```mermaid
flowchart LR
    A([Hold to talk]) --> B[On-device recognition]
    B --> C[Text message]
    T([Type]) --> C
    C --> D[Local host · TCP 7070]
    D --> E[Peer inbox]
    E --> F[Optional local playback]
    classDef edge fill:#12291f,stroke:#75dc98,color:#cdfbe0
    classDef relay fill:#102735,stroke:#67c6e2,color:#cbeafa
    class A,T,E,F edge
    class D relay
```

<details>
<summary><strong>Trace a message across three phones</strong></summary>

```mermaid
sequenceDiagram
    participant A as Phone A · sender
    participant H as Phone B · host
    participant C as Phone C · receiver
    A->>A: Decode speech locally
    A->>H: UTF-8 JSON with message ID and language
    H->>H: Validate and display
    H->>C: Forward without echoing to sender
    C->>C: Display and optionally speak
```

The [TCP service](lib/app/services/tcp_message_service.dart) handles newline-delimited JSON and partial frames. See [transport validation](docs/setup-validation.md) for recovery and framing tests.

</details>

<details>
<summary><strong>Keep messages active in the background</strong></summary>

In radio settings, enable **Keep Connection Active in Background** before starting or joining. The Android foreground service handles the connection and incoming messages. **Disconnect** from the notification or app to stop it. Forced stops and vendor battery settings can interrupt background work.

Read the [background guide](docs/background-connection.md) and [lifecycle checks](docs/background-validation.md).

</details>

## Language packs

[Calculate a download](https://shreeyanshjanu.github.io/offline-multilingual-transceiver/#languages) or inspect the [model manifest](assets/models/stt/model_manifest.json). Sizes below are approximate decimal MB, including tokenizer data.

| Selection | Languages | Download |
| :--- | :--- | ---: |
| English | English | 131.7 MB |
| One Indic | Hindi, Gujarati, Marathi, Kannada, Malayalam, Tamil, Telugu, Bengali or Odia | 197.7 MB |
| English + one Indic | Any mixed pair | 329.3 MB |
| Two Indic | One shared tokenizer | 395.3 MB |

<details>
<summary><strong>How are downloads hosted, checked and recovered?</strong></summary>

The default build requests versioned files from **Firebase Hosting**. Eligible HTTP or transfer failures trigger one attempt against [GitHub Releases](https://github.com/Shreeyanshjanu/offline-multilingual-transceiver/releases/tag/v0.1.0-models). Set `--dart-define=FIREBASE_HOSTING_SITE=` to use only GitHub. No cloud service is involved in message delivery.

```mermaid
flowchart TD
    Start[Select language] --> Local{Files verified?}
    Local -->|Yes| Ready[Ready offline]
    Local -->|No| Source{Firebase configured?}
    Source -->|Yes| F[Firebase Hosting]
    Source -->|No| G[GitHub Releases]
    F -->|Eligible failure| G
    F --> Check{Size and SHA-256 match?}
    G --> Check
    Check -->|Yes| Install[Install verified file]
    Install --> Local
    Check -->|No| Reject[Reject and offer retry]
```

Android can resume a paused download automatically. **Restart this file from 0%** starts only the paused file over. Verified models and the rest of the queue are preserved. [Configure and test Firebase Hosting](docs/firebase-hosting.md).

</details>

## Device tests

**25 December 2026 · Moto G85 5G · Android 16 · Debug build.** The English pack was verified and loaded over USB after a network pause. The production Firebase mirror was verified independently from a computer, not through Android DownloadManager on the phone.

| Check | Result | Coverage |
| :--- | :--- | :--- |
| [Flutter](test/) | 80 passed | UI, state, model recovery and messaging |
| [Kotlin](android/app/src/test/) | 13 passed | Native audio pipeline and local sockets |
| [Android device](android/app/src/androidTest/) | 6 passed | Microphone handoff, recognition, protocol and persistence |
| [Firebase Hosting](docs/firebase-hosting.md) | 12 / 12 files | Emulator and production downloads verified: 1,910,079,371 bytes per catalog |
| Host relay | Passed | Phone forwarded a test between two ADB clients and displayed the message |
| Dart analysis | Clean | No issues in `lib` or `test` |

[![Per-phrase decode times on Android](docs/media/english-decode.svg)](docs/device-check.md)

Each bar is **one decode of a synthetic English phrase**, not total latency or a human accuracy score. All four phrases matched after case and punctuation normalization. [Read the measurements and test commands](docs/device-check.md).

<details>
<summary><strong>What still needs field testing?</strong></summary>

- Two physical phones on Wi-Fi and a hotspot, including reconnection.
- Human speech in noisy conditions and recognition with each Indic pack.
- Audible playback on the target devices with installed offline voices.
- Fresh and interrupted Firebase downloads through Android DownloadManager on a phone.

</details>

## Developer map

| Area | Start here |
| :--- | :--- |
| Flutter | [Screens](lib/app/ui/screens/) · [Widgets](lib/app/ui/widgets/) · [Theme](lib/app/theme/) · [UI flows](docs/UI_MAP_AND_USER_FLOWS.md) |
| State and downloads | [Controller](lib/app/state/app_controller.dart) · [Models](lib/app/services/model_manager.dart) · [Verification](lib/app/services/model_download_service.dart) |
| Native Android | [Speech pipeline](android/app/src/main/kotlin/com/sih/voicebridge/pipeline/) · [Downloads](android/app/src/main/kotlin/com/sih/voicebridge/download/) · [Background relay](android/app/src/main/kotlin/com/sih/voicebridge/connection/) |
| Website | [Static files](site/) · [Live guide](https://shreeyanshjanu.github.io/offline-multilingual-transceiver/) |

<details>
<summary><strong>Troubleshooting and contributing</strong></summary>

- **No device:** Run `adb devices`, unlock the phone and accept USB debugging. Use `flutter run -d DEVICE_ID` for multiple phones.
- **No speech:** Check the microphone permission, model status and installed Android voices. See [STT diagnostics](docs/stt-validation.md).
- **No peers:** Check the host address, port and hotspot client isolation.
- **Build trouble:** Run `flutter clean`, `flutter pub get` and `flutter build apk --debug`. The APK is under `build/app/outputs/flutter-apk/`. Cleaning also removes staged Hosting assets. Release currently uses debug signing; configure production signing before distribution.
- **Changes:** Use a feature branch and open a pull request. Keep UI-only edits in Flutter when practical. Run `flutter analyze lib test`, `flutter test` and an Android build. Exclude secrets, private captures and model exports.

</details>

### Licensing

A final project distribution license has not been declared. Check model and library terms before redistribution. The bundled fonts include their licenses: [Space Grotesk](assets/fonts/spacegrotesk/OFL.txt), [Plus Jakarta Sans](assets/fonts/plusjakartasans/OFL.txt) and [JetBrains Mono](assets/fonts/jetbrainsmono/OFL.txt).

[Back to the top](#itantra)
