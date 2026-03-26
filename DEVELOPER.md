# Developer Guide

This guide covers everything needed to build, test, and ship the game for web, Android, and iOS on a Mac using the command line. It assumes [Homebrew](https://brew.sh) is installed.

---

## Table of contents

1. [Core toolchain](#1-core-toolchain)
2. [Web](#2-web)
3. [Android](#3-android)
4. [iOS](#4-ios)
5. [AdMob setup](#5-admob-setup)
6. [Replacing test ads with real ads](#6-replacing-test-ads-with-real-ads)
7. [npm script reference](#7-npm-script-reference)

---

## 1. Core toolchain

These are required for all targets.

### Haxe and Node

```sh
brew install haxe node
```

Verify:

```sh
haxe --version   # 4.x
node --version   # 20+ recommended
```

### OpenFL and dependencies

```sh
haxelib setup        # accept the default path
haxelib install lime
haxelib install openfl
haxelib install actuate
haxelib install extension-admob
haxelib run lime setup
haxelib run openfl setup
```

---

## 2. Web

No extra tools needed. The web build uses the haxe→JS compiler only.

```sh
# one-off build
npm run web:build

# watching build + live-reload server at http://localhost:8080
npm start
```

---

## 3. Android

### 3.1 Install the Android toolchain

**Java (JDK 17)**

Gradle requires a JDK. JDK 17 is the most broadly compatible version for Android builds:

```sh
brew install --cask temurin@17
```

Add it to your shell profile (`~/.zshrc` or `~/.bash_profile`):

```sh
export JAVA_HOME="/Library/Java/JavaVirtualMachines/temurin-17.jdk/Contents/Home"
export PATH="$JAVA_HOME/bin:$PATH"
```

Reload and verify:

```sh
source ~/.zshrc
java -version   # openjdk 17.x
```

**Android SDK command-line tools**

```sh
brew install --cask android-commandlinetools
```

This installs `sdkmanager` to `/opt/homebrew/share/android-commandlinetools/cmdline-tools/latest/bin/`. Add it and the platform-tools to your path:

```sh
export ANDROID_SDK_ROOT="/opt/homebrew/share/android-commandlinetools"
export PATH="$ANDROID_SDK_ROOT/cmdline-tools/latest/bin:$ANDROID_SDK_ROOT/platform-tools:$PATH"
```

Reload your profile, then install the required SDK components:

```sh
sdkmanager --install "platform-tools" "platforms;android-36" "build-tools;36.0.0"
```

Accept the license when prompted (`y`).

**Android NDK**

```sh
brew install --cask android-ndk
```

Add the NDK to your profile. The NDK toolchain bin directory must also be on `PATH` — it contains `ld.lld` (the LLVM linker) which the compiler calls directly:

```sh
export ANDROID_NDK_HOME="/opt/homebrew/share/android-ndk"
export ANDROID_NDK_TOOLCHAIN="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/darwin-x86_64/bin"
export PATH="$ANDROID_NDK_HOME:$ANDROID_NDK_TOOLCHAIN:$PATH"
```

> The toolchain directory is always named `darwin-x86_64` even on Apple Silicon Macs. The binaries inside are universal and run natively on arm64.

After adding all three blocks your profile should contain something like:

```sh
# Java
export JAVA_HOME="/Library/Java/JavaVirtualMachines/temurin-17.jdk/Contents/Home"
export PATH="$JAVA_HOME/bin:$PATH"

# Android SDK
export ANDROID_SDK_ROOT="/opt/homebrew/share/android-commandlinetools"
export PATH="$ANDROID_SDK_ROOT/cmdline-tools/latest/bin:$ANDROID_SDK_ROOT/platform-tools:$PATH"

# Android NDK
export ANDROID_NDK_HOME="/opt/homebrew/share/android-ndk"
export ANDROID_NDK_TOOLCHAIN="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/darwin-x86_64/bin"
export PATH="$ANDROID_NDK_HOME:$ANDROID_NDK_TOOLCHAIN:$PATH"
```

Reload:

```sh
source ~/.zshrc
```

**Create missing binutils symlinks**

NDK r23+ replaced the old GNU binutils (`aarch64-linux-android-strip`, `arm-linux-androideabi-ar`, etc.) with `llvm-*` equivalents. hxcpp still uses the old names, so you need to create symlinks. Run this once:

```sh
NDK_BIN="/opt/homebrew/share/android-ndk/toolchains/llvm/prebuilt/darwin-x86_64/bin"
mkdir -p ~/bin
for tool in strip ar nm objcopy ranlib; do
  ln -sf "$NDK_BIN/llvm-$tool" ~/bin/aarch64-linux-android-$tool
  ln -sf "$NDK_BIN/llvm-$tool" ~/bin/arm-linux-androideabi-$tool
  ln -sf "$NDK_BIN/llvm-$tool" ~/bin/i686-linux-android-$tool
  ln -sf "$NDK_BIN/llvm-$tool" ~/bin/x86_64-linux-android-$tool
done
```

Make sure `~/bin` is on your `PATH` (add to `~/.zshrc` if not):

```sh
export PATH="$HOME/bin:$PATH"
```

### 3.2 Tell Lime where your SDK is

```sh
haxelib run lime config ANDROID_SDK $ANDROID_SDK_ROOT
haxelib run lime config ANDROID_NDK_ROOT $ANDROID_NDK_HOME
haxelib run lime config JAVA_HOME $JAVA_HOME
```

Verify the config was saved:

```sh
haxelib run lime config
```

You should see all three paths listed.

### 3.3 Set up an Android emulator (AVD)

You can run the game without a physical device using an Android Virtual Device.

Install the emulator and a system image:

```sh
sdkmanager --install "emulator" "system-images;android-35;google_apis;arm64-v8a"
```

Create an AVD named `pixel8`:

```sh
avdmanager create avd -n pixel8 -k "system-images;android-35;google_apis;arm64-v8a" --device "pixel_8"
```

Start the emulator in the background:

```sh
$ANDROID_SDK_ROOT/emulator/emulator -avd pixel8 -no-snapshot-save &
```

Wait for the home screen to appear (takes ~30–60 seconds on first boot), then confirm it is visible to `adb`:

```sh
adb devices   # should list one device as "emulator-5554  device"
```

### 3.4 Build and run

```sh
# Build a debug APK
npm run android:build

# Build and sideload onto a connected device or running emulator
npm run android:test

# Build and run on the AVD emulator specifically
npm run android:emulator

# Build a release APK (unsigned — see signing below)
npm run android:build:release
```

The APK is output to `Export/android/bin/`.

### 3.5 Signing a release build

To install a release APK on a device or submit to the Play Store it must be signed. Create a keystore once:

```sh
keytool -genkey -v -keystore android.keystore -alias piratepig \
  -keyalg RSA -keysize 2048 -validity 10000
```

Then uncomment and update the certificate line in `project.xml`:

```xml
<section if="release-sign">
  <certificate path="android.keystore" alias="piratepig" if="android" />
</section>
```

Build with:

```sh
openfl build android -release -Drelease-sign
```

> Keep `android.keystore` out of version control — add it to `.gitignore`.

---

## 4. iOS

### 4.1 Install Xcode

Xcode is required. Install it from the Mac App Store:

```
App Store → search "Xcode" → Get
```

It is a large download (~10 GB). Once installed, accept the licence and install components:

```sh
sudo xcodebuild -license accept
xcodebuild -runFirstLaunch
```

Verify:

```sh
xcodebuild -version   # Xcode 15.x or later
```

> **Cost:** Building for the iOS **Simulator** is completely free — no Apple Developer account needed. A paid Apple Developer account ($99/yr) is only required to deploy to a real physical iPhone or iPad.

### 4.2 Download the AdMob iOS frameworks

The `extension-admob` library needs the Google Mobile Ads SDK frameworks to be downloaded once before you can compile for iOS. Run the setup script that ships with the library:

```sh
cd "$(haxelib path extension-admob | head -1)"
chmod +x setup_admob_ios.sh && ./setup_admob_ios.sh
cd -
```

This downloads and unpacks the Google Mobile Ads SDK xcframeworks into:
```
<haxelib>/extension-admob/3,0,1/project/admob-ios/frameworks/
  arm64/                         ← real device
  arm64_x86_64-simulator/        ← simulator
```

You only need to re-run this when updating the `extension-admob` version.

### 4.3 Update SKAdNetworkItems

Apple requires a current `SKAdNetworkItems` list for privacy compliance. Google publishes the current list at:

https://developers.google.com/admob/ios/privacy/strategies

Open that page, copy the full `<array>…</array>` block, and paste it into the plist template inside the extension:

```sh
ADMOB_LIB="$(haxelib path extension-admob | head -1)"
open "$ADMOB_LIB/templates/ios/template/{{app.file}}/admob-Info.plist"
```

Replace the existing `<key>SKAdNetworkItems</key><array>…</array>` section with the one you copied.

### 4.4 Build and run

```sh
# Build for device (requires paid Apple Developer account for deployment)
npm run ios:build

# Build and launch in the iOS Simulator (free — no Apple account needed)
npm run ios:simulator

# Build release
npm run ios:build:release
```

The Xcode project is generated at `Export/ios/`. If you need to open it in Xcode for manual signing or archive submission:

```sh
open Export/ios/*.xcodeproj
```

---

## 5. AdMob setup

A Google AdMob account is **free**. You do not need a published app or any app store listing to get started — test ads work immediately.

### 5.1 Create an AdMob account

Go to https://admob.google.com and sign in with a Google account.

### 5.2 Add your app

1. In the AdMob console click **Apps → Add app**.
2. Choose the platform (Android or iOS). Repeat for the other platform — you get a separate app entry for each.
3. When asked "Is the app listed on a supported app store?" choose **No** — you don't need a store listing to test.
4. Give the app a name (e.g. `Pirate Pig Android`) and click **Add**.
5. Copy the **App ID** — it looks like `ca-app-pub-XXXXXXXXXXXXXXXX~XXXXXXXXXX`.

### 5.3 Create ad units

Inside each app in the AdMob console:

1. Click **Ad units → Add ad unit**.
2. Create a **Banner** ad unit. Copy the **Ad Unit ID** (`ca-app-pub-XXXX/XXXXXXXXXX`).
3. Create an **Interstitial** ad unit. Copy its Ad Unit ID too.

### 5.4 Put the IDs in the project

**App IDs → `project.xml`**

```xml
<setenv name="ADMOB_APPID" value="ca-app-pub-XXXXXXXXXXXXXXXX~XXXXXXXXXX" if="android"/>
<setenv name="ADMOB_APPID" value="ca-app-pub-XXXXXXXXXXXXXXXX~XXXXXXXXXX" if="ios"/>
```

**Ad Unit IDs → `Source/piratepig/PiratePig.hx`**

```haxe
#if android
private static final BANNER_ID:String      = "ca-app-pub-XXXX/XXXXXXXXXX";
private static final INTERSTITIAL_ID:String = "ca-app-pub-XXXX/XXXXXXXXXX";
#elseif ios
private static final BANNER_ID:String      = "ca-app-pub-XXXX/XXXXXXXXXX";
private static final INTERSTITIAL_ID:String = "ca-app-pub-XXXX/XXXXXXXXXX";
#end
```

Also change the `Admob.init()` call in `PiratePig.hx` to disable test mode:

```haxe
Admob.init(false);   // was true during development
```

> **Note:** The App ID and Ad Unit ID are two different things. The App ID (`~`) goes in `project.xml`. The Ad Unit IDs (`/`) go in the source code.

---

## 6. Replacing test ads with real ads

During development the code uses Google's official test Ad Unit IDs. These always return fake ads and will never generate revenue or policy violations regardless of how many times they are shown.

| Condition | What to use |
|---|---|
| Local dev / emulator / simulator | Test IDs already in the code |
| Real device before launch | Test IDs — real ads on an unreleased app violate AdMob policy |
| Production release | Your real Ad Unit IDs from the AdMob console |

When you are ready to release, follow section 5.4 above and set `Admob.init(false)`.

---

## 7. npm script reference

| Script | Command | Notes |
|---|---|---|
| `npm start` | watch + live-reload server | web dev |
| `npm run web:build` | `openfl build html5` | |
| `npm run android:build` | `openfl build android` | debug APK |
| `npm run android:build:release` | `openfl build android -release` | |
| `npm run android:test` | `openfl test android` | deploy to device/emulator |
| `npm run android:emulator` | `openfl test android -emulator` | targets AVD specifically |
| `npm run ios:build` | `openfl build ios` | |
| `npm run ios:build:release` | `openfl build ios -release` | |
| `npm run ios:test` | `openfl test ios` | deploy to device |
| `npm run ios:simulator` | `openfl test ios -simulator` | free, no Apple account needed |


## programming

### screen resolution

```ts
import openfl.Lib;
import openfl.system.Capabilities;

// Stage dimensions (points, not pixels — already DPI-scaled on mobile)
var w = Lib.current.stage.stageWidth;
var h = Lib.current.stage.stageHeight;

// Actual physical pixel dimensions
var pw = Lib.current.stage.window.width;
var ph = Lib.current.stage.window.height;

// Screen DPI
var dpi = Capabilities.screenDPI;

// Screen pixel dimensions (may differ from window on some targets)
var sw = Capabilities.screenResolutionX;
var sh = Capabilities.screenResolutionY;
```

Practical approach — scale to a virtual canvas
The most common pattern in OpenFL games is to pick a design resolution and scale everything to fit, rather than branching on specific sizes:

```ts
private static inline var DESIGN_W:Int = 800;
private static inline var DESIGN_H:Int = 600;
private function resize(w:Int, h:Int):Void {
    var scale = Math.min(w / DESIGN_W, h / DESIGN_H);
    
    // scale your root container instead of individual elements
    game.scaleX = game.scaleY = scale;
    game.x = (w - DESIGN_W * scale) / 2;
    game.y = (h - DESIGN_H * scale) / 2;
}

```

The demo-game already does manual per-element scaling in PiratePig.hx — a single root container scale is cleaner and handles any resolution automatically.

If you need DPI buckets (like Android's ldpi/mdpi/hdpi)

```ts
var dpi = Capabilities.screenDPI;
var density = if (dpi >= 480) "xxxhdpi"
    else if (dpi >= 320) "xxhdpi"
    else if (dpi >= 240) "xhdpi"
    else if (dpi >= 160) "hdpi"
    else "mdpi";
```

Then load different assets based on density, or apply a multiplier to font sizes / UI element sizes.

Device model — if you really need it

```ts
// e.g. "iPhone", "iPad", "Android" — not the specific model
Capabilities.manufacturer;   // "Google Android", "Apple iOS"
Capabilities.os;             // "iPhone OS 17.x", "Android 14"
Capabilities.version;        // Flash/OpenFL runtime version string
```
