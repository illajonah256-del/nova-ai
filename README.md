# NOVA AI — Android + iOS Flutter source

NOVA AI is a cross-platform starter app with a chat interface, speech-to-text, text-to-speech, configurable OpenAI-compatible endpoint, and web shortcuts.

## Build Android APK
GitHub Actions builds an APK automatically after a push to main. Open the repository's Actions tab, select **Build NOVA AI Android APK**, and download the artifact named **nova-ai-android-apk** when the run succeeds.

## Run locally
Install Flutter (stable, Dart 3.3+), then run:
```sh
flutter create . --platforms=android,ios
flutter pub get
flutter run
```

## Configure AI
Open NOVA AI > Settings and enter your provider base URL, model, and API key. AI answers require an API key and internet access. Speech and web shortcuts can be used without one.

## iOS
Build on macOS with Xcode. iOS signing and App Store distribution require Apple's tools and account.

## Limitations
This is a starter, not a full Siri/Bixby/Google replacement. No always-on wake word. Some device shortcuts are placeholders. Do not ship a shared API key in a client app. This source has not yet been validated on physical devices.
