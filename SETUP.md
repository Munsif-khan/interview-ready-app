# Interview Ready - Phase 1 Setup

All Phase 1 Dart code is already in `lib/`. This file covers the parts that are NOT Dart code:
the Android/iOS platform folders, the logo PNG files and the Firebase console.

## 1. Create the Android and iOS folders (they are missing)

Run in the project root:

```
flutter create . --org com.interviewready --project-name interview_ready --platforms=android,ios
flutter pub get
```

This keeps your existing `lib/` and `pubspec.yaml`.
Your Android package name will be `com.interviewready.interview_ready`.

## 2. Generate the logo files

```
flutter test test/generate_logo_test.dart
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

This draws `assets/logo/app_icon.png`, `foreground.png` and `symbol_white.png`
from the vector logo, then builds the launcher icon and native splash.

## 3. Android settings

### android/app/build.gradle (or build.gradle.kts)
- `minSdk = 23` (Firebase Auth needs 23 or higher)
- Core library desugaring (needed by flutter_local_notifications):

```
android {
    compileOptions {
        isCoreLibraryDesugaringEnabled = true      // Groovy: coreLibraryDesugaringEnabled true
    }
}
dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
```
- Apply the Google services plugin (`com.google.gms.google-services`) in
  `android/settings.gradle(.kts)` and `android/app/build.gradle(.kts)`
  (Firebase console shows the exact lines when you add the Android app).

### android/app/src/main/AndroidManifest.xml
Add before `<application>`:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.RECORD_AUDIO"/>
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
<uses-permission android:name="android.permission.VIBRATE"/>
<uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM"/>
<queries>
    <intent><action android:name="android.speech.RecognitionService"/></intent>
    <intent><action android:name="android.intent.action.TTS_SERVICE"/></intent>
    <intent>
        <action android:name="android.intent.action.VIEW"/>
        <data android:scheme="https"/>
    </intent>
</queries>
```

Inside `<application>` add (use the real AdMob app id before release):

```xml
<meta-data
    android:name="com.google.android.gms.ads.APPLICATION_ID"
    android:value="ca-app-pub-3940256099942544~3347511713"/>
<receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver"/>
<receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
    <intent-filter>
        <action android:name="android.intent.action.BOOT_COMPLETED"/>
        <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
    </intent-filter>
</receiver>
```

## 4. iOS settings

- `ios/Podfile`: set `platform :ios, '13.0'`
- `ios/Runner/Info.plist` add:

```xml
<key>NSMicrophoneUsageDescription</key>
<string>Interview Ready uses the microphone so you can speak your interview answers.</string>
<key>NSSpeechRecognitionUsageDescription</key>
<string>Interview Ready turns your spoken answers into text to check them.</string>
<key>GADApplicationIdentifier</key>
<string>ca-app-pub-3940256099942544~1458002511</string>
<key>UIBackgroundModes</key>
<array><string>remote-notification</string></array>
<key>CFBundleURLTypes</key>
<array><dict><key>CFBundleURLSchemes</key>
<array><string>REVERSED_CLIENT_ID_FROM_GoogleService-Info.plist</string></array></dict></array>
```
- In Xcode enable Push Notifications and Background Modes (Remote notifications).

## 5. Firebase console

1. Create a Firebase project, add the Android app (`com.interviewready.interview_ready`) and the iOS app.
2. Download `google-services.json` -> `android/app/` and `GoogleService-Info.plist` -> `ios/Runner/`.
3. Add SHA-1 and SHA-256 (needed for Google Sign-In and Phone OTP):
   `cd android && gradlew signingReport` (Windows) and copy both values of the `debug` variant
   into Project settings -> Your apps -> Android -> Add fingerprint. Download `google-services.json` again.
4. Authentication -> Sign-in method: enable Google, Email/Password, Phone.
5. Create Firestore (production mode) and Storage.
6. Deploy rules and indexes:

```
npm install -g firebase-tools
firebase login
firebase use --add
firebase deploy --only firestore:rules,firestore:indexes,storage
```

## 6. Run and test

```
flutter analyze
flutter run
```

Test checklist:
- Splash shows 1.5 s, then 3 onboarding pages (first launch only).
- Login: Google, Email sign up/login, Phone OTP (use a Firebase test number while developing).
- New user gets `users/{uid}` with `credits: 1` and a 6-character `referralCode`.
- Referral code typed on login is saved in `referredBy` only when the code exists.
- My Interview: all fields validated, green snackbar on save, `interviews_profile/{uid}` and `prep_plans/{uid}` appear.
- Close and reopen: app goes straight to Home (profile exists).
- Switch dark mode and Urdu (RTL) in a 360px wide emulator: no overflow.

## What comes next

Phase 2: Bottom navigation shell, Home, Choose Mode, AiService (aiProxy), InterviewProvider,
Text interview, session saving and credit deduction. AI features need the `aiProxy` Cloud Function
(delivered in Phase 8) to be deployed before they return real questions.
