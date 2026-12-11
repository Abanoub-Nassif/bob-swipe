# Bob Swipe

Turns the phone's fingerprint sensor into a system-wide button.

On this phone (Infinix HOT 9 Play, Android 10) the rear fingerprint sensor sends exactly one key
event for every touch: `KEYCODE_F11`. Press, hold, and swipe in any direction all produce that same
key, so direction is not available and the app does not try to read it. It turns the single key into
three actions by timing instead:

| Gesture | Action |
| --- | --- |
| Short press | Swipe up on the screen (next video, next page) |
| Double press | Tap in the centre of the screen (a like on TikTok / Instagram) |
| Long press | System back |

It works in other apps, not only inside this one, because the work is done by an
`AccessibilityService` that requests filtered key events.

## Enabling it

1. Install the APK.
2. Open the app and press **شغّل الخدمة**.
3. In the system settings that open: **إمكانية الوصول ← بوب سفايب ← تشغيل**.
4. Come back to the app; the status turns to **شغالة** and the log starts filling.

The screen shows the last few actions with their time and how the press was read (short, double,
long), which is the quickest way to check the timings feel right.

## How it works

- `BobAccessibilityService` sets `FLAG_REQUEST_FILTER_KEY_EVENTS`, receives `onKeyEvent`, and
  **always returns `false`** so the key is never swallowed.
- The sensor repeats the key while it is held. Repeats never start a press and never emit anything.
- `SwipeEngine` is a small state machine that decides short / double / long from the key timeline.
  Its timings are constructor parameters and easy to tune:

  | Constant | Default | Meaning |
  | --- | --- | --- |
  | `longPressMs` | 550 ms | held longer than this is a long press (fires while still held) |
  | `doubleTapWindowMs` | 320 ms | time after a release to catch the second press |
  | `minPressGapMs` | 90 ms | a down closer than this to the last release is repeat noise |

- Actions are performed with `dispatchGesture` (an upward swipe stroke, or a tap stroke at the
  centre of the screen) and `performGlobalAction(GLOBAL_ACTION_BACK)`.
- Android 7.0+ (`minSdk 24`), target SDK 29, universal release APK with both `armeabi-v7a` and
  `arm64-v8a`.

## Privacy

No internet permission, no analytics, no network code at all. Nothing leaves the device: the
service only reads one key and performs gestures.

## Build

```bash
flutter pub get
flutter test                          # Dart tests
flutter build apk --release --target-platform android-arm,android-arm64
cd android && ./gradlew testDebugUnitTest   # timing state machine tests
```

CI builds the APK on every push to `main` and uploads it as the `bob-swipe-apk` artifact, printing
its size and sha256 in the run log. The release APK is signed with the project key, which is kept in
repository secrets (`KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_PASSWORD`, `KEY_ALIAS`) and never
committed. Without those secrets CI still builds, debug-signed.

## Limitations

- Direction of a swipe on the sensor is not readable on this phone, by the app or by anything else.
- The service only reacts while the screen is on and unlocked, like any accessibility service.
- An app that captures keys before the accessibility layer (rare) would not be reached.
