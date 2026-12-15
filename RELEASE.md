# Building Town Shoppy for the stores

How to produce the Android (`.aab`) and iOS (`.ipa`) store builds from this
repository. Written for whoever does the build, including a team that has
not worked on the app before.

| | |
|---|---|
| App name | Town Shoppy (launcher label: TownShoppy) |
| Android application ID | `com.townshoppy.customer` |
| iOS bundle ID | `com.townshoppy.customer` |
| Version | `version:` in `pubspec.yaml` (`1.0.0+1` = name 1.0.0, build 1) |
| Min Android | 7.0 (API 24) |
| Min iOS | 15.0 |

## 0. Tools

The project is set up for **Flutter 3.50.1 (Dart 3.14)**, the stable release
of November 2026. `pubspec.yaml` refuses an older Flutter.

| Tool | Version |
|---|---|
| Flutter | 3.50.1 stable or newer (`flutter --version`) |
| Java (JDK) | 21 for the build itself. Gradle downloads it automatically if the machine has none (`android/gradle/gradle-daemon-jvm.properties`); Java 17 or newer is enough to start Gradle. |
| Gradle | 9.5.0 (downloaded by the wrapper; nothing to install) |
| Android Gradle Plugin | 9.3.1 |
| Kotlin | 2.4.20 |
| Android SDK | Platform 36; the NDK is downloaded on the first build |
| Xcode (iOS only) | The version your Flutter release asks for in `flutter doctor` |

If a build fails right after pulling new code or upgrading Flutter, old
build output is the usual cause. Start clean:

```bash
flutter clean
```

```bash
flutter pub get
```

On a Mac, also remove the iOS pods before an iOS build:

```bash
rm -rf ios/Pods ios/Podfile.lock
```

`flutter doctor` should show no problem for the platform you are building.

## 1. Server addresses

A `--release` build uses the production servers by default
(`lib/core/config/env.dart`), so `flutter build appbundle --release` on its
own reaches the real API. Debug and profile builds still default to
`http://10.0.2.2:8000`, the Android-emulator-only address.

To point a release build somewhere else, pass the flags; they always win.
The production values, for reference:

```
--dart-define=APP_ENV=production
--dart-define=API_BASE_URL=https://api.townshoppy.com/api/v1
--dart-define=MERCHANT_WEB_URL=https://app.townshoppy.com
--dart-define=CUSTOMER_WEB_URL=https://customer.townshoppy.com
```

After building, install the build and sign in once before uploading it.

## 2. Android signing (once)

The upload keystore and its passwords are **not** in the repository and must
never be committed (`key.properties`, `*.jks` and `*.keystore` are
git-ignored).

1. Create the upload keystore. The command asks for the passwords; choose
   them yourself and store them in a password manager:

   ```bash
   keytool -genkey -v -keystore android/app/upload-keystore.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```

2. Copy `android/key.properties.example` to `android/key.properties` and fill
   in the two passwords.

3. Keep a backup of the `.jks` file and the passwords somewhere safe. With
   Play App Signing enabled (the Play Console default) a lost upload key can
   be reset by Google; without it, a lost key means the app can never be
   updated again.

If `android/key.properties` is missing, a release build is signed with the
debug key and the Play Console rejects it.

## 3. Build

```bash
flutter pub get
```

Android App Bundle (output: `build/app/outputs/bundle/release/app-release.aab`):

```bash
flutter build appbundle --release --dart-define=APP_ENV=production --dart-define=API_BASE_URL=https://api.townshoppy.com/api/v1 --dart-define=MERCHANT_WEB_URL=https://app.townshoppy.com --dart-define=CUSTOMER_WEB_URL=https://customer.townshoppy.com
```

iOS (needs a Mac, Xcode and the Apple developer team's signing set up in
`ios/Runner.xcworkspace`; output under `build/ios/ipa/`):

```bash
flutter build ipa --release --dart-define=APP_ENV=production --dart-define=API_BASE_URL=https://api.townshoppy.com/api/v1 --dart-define=MERCHANT_WEB_URL=https://app.townshoppy.com --dart-define=CUSTOMER_WEB_URL=https://customer.townshoppy.com
```

For each later release, raise both parts of `version:` in `pubspec.yaml`
first (the number after `+` must increase on every upload).

## 4. Push notifications

**Android** is connected to the Firebase project `town-shoppy`:
`android/app/google-services.json` is in the repository and the Google
services Gradle plugin reads it at build time. Nothing to add.

**iOS** is not connected yet: there is no `ios/Runner/GoogleService-Info.plist`.
The iOS app builds and runs normally without it and simply receives no push
notifications. To turn them on, add that file from the same Firebase project
to the Runner target, enable the Push Notifications capability in Xcode, and
upload an APNs key to Firebase.

## 5. What the store reviewers need

- **Privacy policy:** https://townshoppy.com/privacy-policy/
- **Account deletion (web):** https://townshoppy.com/delete-account/
- **Account deletion (in app):** Profile > Account > Delete account.
- **Test login:** reviewers cannot receive a one-time code, so give them a
  mobile number and password. Create the demo customer on the API server
  (it asks for the password at a hidden prompt):

  ```bash
  php artisan account:make-review-demo 9000000001
  ```

  Run it again if a reviewer deletes the account while testing deletion.

## 6. Permissions the app asks for

Declare these in the stores' privacy forms; each is requested only when the
feature is used.

| Permission | Why |
|---|---|
| Location (while in use) | Shows shops near the customer; shop owners place their shop on a map. Not stored against the customer, no background tracking. |
| Camera | Scans a shop's QR code; shop owners photograph a logo. |
| Photos | Picking a profile photo or shop image. |
| Notifications | Coins, coupons, redemptions and prizes. |
