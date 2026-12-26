# StarLive

StarLive Flutter migration source and mobile web preview.

## Repository structure
- `index.html`: public mobile preview site (demonstration UI only).
- `.github/workflows/pages.yml`: GitHub Pages deployment.
- `flutter/lib/main.dart`: Flutter app shell with WebView and tab navigation.
- `flutter/lib/star_live_bridge.dart`: JavaScript/native bridge, Douyin share URL parsing and history.
- `flutter/pubspec.yaml`: Flutter dependencies and asset declarations.

## Project status
- Flutter source shell and native bridge are committed.
- Original source assets and the 326 gift MP4 files are maintained in the local source package; they are not uploaded to this repository yet because the media collection is about 836 MB.
- Real Douyin livestream playback, audio, comments and gift events are not connected. The app explicitly reports this rather than fabricating live data.
- The public GitHub Pages site is a separate visual demo, not a full Flutter runtime.

## Build
Install Flutter 3.24+ and run:
```sh
cd flutter
flutter pub get
flutter create --platforms=android,ios .
flutter run
```
For release builds use `flutter build apk --release` or build iOS on macOS with Xcode.
