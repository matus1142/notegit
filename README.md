# Build Instructions

## Prerequisites

### For Rust Backend
- Rust toolchain (install from https://rustup.rs/)
- For Android: Android NDK
- For Linux: standard build tools (`build-essential` on Ubuntu)

### For Flutter Frontend
- Flutter SDK (install from https://flutter.dev/)
- For Android: Android Studio with Android SDK
- For Linux: GTK development libraries

## Building the Rust Backend

### For Linux

```bash
cd rust_backend
cargo build --release
```

The compiled library will be at `target/release/libnotes_backend.so`

### For Android

First, add Android targets:

```bash
rustup target add aarch64-linux-android armv7-linux-androideabi
```

Then build for each architecture:

```bash
# Set NDK path
export NDK_HOME=/path/to/android-ndk

# Build for ARM64
cargo build --target aarch64-linux-android --release

# Build for ARMv7
cargo build --target armv7-linux-androideabi --release
```

Copy the libraries to Flutter's jniLibs:

```bash
mkdir -p flutter_app/android/app/src/main/jniLibs/arm64-v8a
mkdir -p flutter_app/android/app/src/main/jniLibs/armeabi-v7a

cp target/aarch64-linux-android/release/libnotes_backend.so \
   flutter_app/android/app/src/main/jniLibs/arm64-v8a/

cp target/armv7-linux-androideabi/release/libnotes_backend.so \
   flutter_app/android/app/src/main/jniLibs/armeabi-v7a/
```

### For Linux Desktop (Flutter)

Copy the library to Flutter's build directory:

```bash
mkdir -p flutter_app/linux
cp target/release/libnotes_backend.so flutter_app/linux/
```

## Building the Flutter App

### For Android

```bash
cd flutter_app
flutter build apk --release
# Or for app bundle
flutter build appbundle --release
```

The APK will be at `build/app/outputs/flutter-apk/app-release.apk`

### For Linux

```bash
cd flutter_app
flutter build linux --release
```

The executable will be in `build/linux/x64/release/bundle/`

## Project Structure

```
notes_app/
├── rust_backend/
│   ├── Cargo.toml
│   ├── src/
│   │   ├── lib.rs          # Main backend with FFI
│   │   └── github_sync.rs  # GitHub sync functionality
│   └── target/             # Compiled libraries
│
├── flutter_app/
│   ├── pubspec.yaml
│   ├── lib/
│   │   ├── main.dart
│   │   ├── ffi/
│   │   │   └── native_bridge.dart  # FFI bridge
│   │   ├── models/
│   │   │   ├── notebook.dart
│   │   │   └── note.dart
│   │   └── screens/
│   │       ├── home_screen.dart
│   │       └── note_editor_screen.dart
│   ├── android/
│   │   └── app/src/main/jniLibs/  # Android native libraries
│   └── linux/                      # Linux native libraries
```

## Running the App

### Android
```bash
flutter run
```

### Linux Desktop
```bash
flutter run -d linux
```

## Features Implemented

✅ Cross-platform (Linux and Android)
✅ Lightweight - uses native Rust backend with SQLite
✅ Notebook management (create, edit, delete)
✅ Note management with Markdown support
✅ Markdown editor with preview toggle
✅ One-click backup export
✅ GitHub sync functionality
✅ Low memory footprint

## GitHub Sync Setup

1. Create a GitHub repository for backups
2. Generate a Personal Access Token (Settings → Developer settings → Personal access tokens)
3. In the app, click the cloud upload icon
4. Enter your GitHub username, email, and token
5. The app will commit and push your notes backup

## Notes

- The app uses SQLite for local storage (minimal RAM usage)
- All data is stored in the app's documents directory
- GitHub sync requires internet connection
- Markdown preview supports standard Markdown syntax