# ASTA V0.5 — Advanced Smart Technology Assistant

## Included
- Chat interface and locally saved conversation history.
- Basic offline rule-based replies for greetings, identity, date, time, help and task count.
- Local tasks: add, complete, delete and set Low/Normal/High priority.
- Personal notes saved locally on the phone.
- Speech-to-text input, subject to Android speech service availability.
- Text-to-speech replies using the installed Android system voice.

## GitHub-only build
Repository: https://github.com/Inzu-Noire/ASTA0.5

Add or replace these files in the repository, preserving their paths:
- `pubspec.yaml`
- `lib/main.dart`
- `android/AndroidManifest.xml`
- `.github/workflows/build.yml`

Commit to `main`. Open the repository's Actions tab, open the successful **ASTA V0.5 Android Build** run, download the **ASTA-V0.5-APK** artifact ZIP, extract it, and install the APK.

## Honest limitations
This is a first functional milestone, not a complete Jarvis-like AI. Chat replies are rule-based and offline, not a generative AI model. No cloud AI, scheduled notifications, recurring tasks, due-date alarms, always-listening background mode, or phone-wide automation is included yet. Voice input depends on a compatible Android speech recognition service. Chat, tasks and notes are stored locally and may be lost if app data is cleared or the app is uninstalled.
