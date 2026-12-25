# Firebase Hosting for speech models

The runtime needs public, immutable model files, not an online database. The original manifest uses GitHub Releases. There is no Supabase client, table migration or Supabase storage URL in the tracked app. The mirror is built from the checked model exports, not a copy of any unrelated remote bucket.

## Before deploying

Use a **dedicated empty Firebase Hosting site**. The root [firebase.json](../firebase.json) deploys only the model folder to the default Hosting site of the project you specify. Do not use it against an existing website: a deployment replaces that site's served content. The project guide lives separately on GitHub Pages. Do not upload private files, service accounts, APKs or transcripts.

The 12 public files total 1,910,079,371 bytes. The largest is under 198 MB. Review [Firebase Hosting limits and transfer quotas](https://firebase.google.com/docs/hosting/usage-quotas-pricing) before publishing or running a remote verification. This uses Hosting, not [Cloud Storage for Firebase](https://firebase.google.com/docs/storage/faqs-storage-changes-announced-sept-2024). No billing upgrade or Firebase SDK is required by the client.

## Stage and verify locally

Use Node.js 22 and the Firebase CLI. The staging script reads the [STT manifest](../assets/models/stt/model_manifest.json), prefers matching filenames in the ignored `release-models/` folder and otherwise uses the checked-out Git LFS assets. If needed run `git lfs pull`. It checks byte lengths and SHA-256 and stages only allowlisted files under `build/firebase-models/models/v0.1.0/`. Never deploy a partial or failed stage.

```sh
node tools/firebase-models.mjs stage
firebase emulators:exec --project demo-itantra --only hosting "node tools/firebase-models.mjs emulator"
```

On 25 December 2026 both checks returned 12 verified files. The second downloaded and hashed every file through the local Firebase Hosting emulator. No production uploads are implied by these checks.

## Publish to an authorized project

Sign in locally with `firebase login --reauth` if necessary, then run `firebase projects:list`. Replace `PROJECT_ID` with the selected dedicated project ID. Confirm its default site ID with `firebase hosting:sites:list --project PROJECT_ID`. On Windows, use `firebase.cmd` if PowerShell blocks the shim.

```sh
firebase deploy --only hosting --project PROJECT_ID
node tools/firebase-models.mjs verify SITE_ID
```

The second command downloads the entire 1.91 GB catalog from the public site. Only after successful verification, build using the Hosting site ID, not a URL, API key or storage bucket:

```sh
flutter run --dart-define=FIREBASE_HOSTING_SITE=SITE_ID
flutter build apk --debug --dart-define=FIREBASE_HOSTING_SITE=SITE_ID
```

The catalog requests `https://SITE_ID.web.app/models/v0.1.0/FILE_NAME`. The Android download manager handles transfers. Some terminal network or HTTP failures trigger a single GitHub mirror attempt. A checksum mismatch rejects the file, and a paused transfer can be restarted explicitly. The client still verifies all files against the bundled manifest, regardless of host.

## Cutover and rollback

On a fresh test install, download one English and one Indic pack, verify both load, then try local speech after disconnecting internet access while keeping the LAN connected. Check the Hosting request logs or metrics as appropriate; an existing cached file or a successful fallback alone does not prove Firebase delivery. Build without the define to restore GitHub-only downloads. Do not retire any older file storage until the deployed path and any additional assets have been checked.
