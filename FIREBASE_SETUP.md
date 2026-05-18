# Firebase Setup Instructions

This guide will help you configure Firebase for the Women Safety App.

## Prerequisites
- A Firebase project created at [https://console.firebase.google.com/](https://console.firebase.google.com/)
- Flutter project with Firebase dependencies added (already done in pubspec.yaml)

## Step 1: Create Firebase Project
1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Click "Add project"
3. Enter project name (e.g., "women-safety-app")
4. Follow the setup wizard

## Step 2: Add Android App
1. In Firebase Console, click the Android icon to add an Android app
2. Package name: `com.example.women_saftey_app` (check your `android/app/build.gradle` for the actual package name)
3. Download `google-services.json`
4. Place `google-services.json` in `android/app/` directory
5. Add the following to `android/build.gradle` (project level):

```gradle
buildscript {
    dependencies {
        classpath 'com.google.gms:google-services:4.3.15'
    }
}
```

6. Add the following to `android/app/build.gradle` (app level):

```gradle
apply plugin: 'com.google.gms.google-services'
```

## Step 3: Add iOS App
1. In Firebase Console, click the iOS icon to add an iOS app
2. Bundle ID: `com.example.womenSafteyApp` (check your `ios/Runner.xcodeproj/project.pbxproj` for the actual bundle ID)
3. Download `GoogleService-Info.plist`
4. Place `GoogleService-Info.plist` in `ios/Runner/` directory
5. Add the following to `ios/Runner/Info.plist`:

```xml
<key>FirebaseAppDelegateEnabled</key>
<true/>
```

6. Open `ios/Runner.xcworkspace` in Xcode and add the `GoogleService-Info.plist` file

## Step 4: Enable Authentication
1. In Firebase Console, go to "Authentication" section
2. Click "Get Started"
3. Enable "Email/Password" sign-in method
4. Click "Save"

## Step 5: Install Dependencies
Run the following commands in your project root:

```bash
flutter pub get
cd android
./gradlew clean
cd ..
flutter run
```

## Step 6: Test Authentication
1. Run the app
2. Try to sign up with a new account
3. Verify the user appears in Firebase Console > Authentication
4. Try to login with the created account
5. Test logout functionality

## Troubleshooting

### Android Build Issues
If you encounter build errors, try:
```bash
cd android
./gradlew clean
./gradlew build
cd ..
flutter clean
flutter pub get
```

### iOS Build Issues
If you encounter build errors on iOS:
1. Open `ios/Runner.xcworkspace` in Xcode
2. Clean the build folder (Cmd+Shift+K)
3. Rebuild the project

### Firebase Initialization Errors
Make sure:
- `google-services.json` is in `android/app/`
- `GoogleService-Info.plist` is in `ios/Runner/`
- Authentication is enabled in Firebase Console
- Package name/bundle ID matches Firebase Console

## Additional Firebase Services (Optional)

### Cloud Firestore (Database)
To add Cloud Firestore for storing emergency contacts and user data:

1. Add dependency to `pubspec.yaml`:
```yaml
cloud_firestore: ^4.14.0
```

2. Enable Firestore in Firebase Console
3. Update security rules as needed

### Cloud Storage (for profile images)
To add Cloud Storage for storing user profile images:

1. Add dependency to `pubspec.yaml`:
```yaml
firebase_storage: ^11.6.0
```

2. Enable Storage in Firebase Console
3. Update security rules as needed
