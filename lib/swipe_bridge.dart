import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// What the fingerprint press turned into.
enum SwipeAction { swipeUp, tapCenter, back, unknown }

SwipeAction actionFromName(String? name) {
  switch (name) {
    case 'SWIPE_UP':
      return SwipeAction.swipeUp;
    case 'TAP_CENTER':
      return SwipeAction.tapCenter;
    case 'BACK':
      return SwipeAction.back;
  }
  return SwipeAction.unknown;
}

String actionLabel(SwipeAction action) {
  switch (action) {
    case SwipeAction.swipeUp:
      return 'سحب لأعلى';
    case SwipeAction.tapCenter:
      return 'دبل تاتش في النص';
    case SwipeAction.back:
      return 'رجوع';
    case SwipeAction.unknown:
      return 'حركة';
  }
}

class SwipeEntry {
  const SwipeEntry(this.action, this.at);

  final SwipeAction action;
  final DateTime at;
}

/// Thin bridge to the accessibility service that reads the fingerprint key.
class SwipeBridge {
  static const MethodChannel _method = MethodChannel('bob_swipe/service');
  static const EventChannel _log = EventChannel('bob_swipe/log');

  /// The real service only exists on Android. Everywhere else (the web build
  /// used for previewing the design) we show a demo state so the screen can be
  /// reviewed without a phone.
  static bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static bool get demo => !isAndroid;

  static bool get _demoEnabled => Uri.base.queryParameters['state'] != 'off';

  static Future<bool> isEnabled() async {
    if (!isAndroid) return _demoEnabled;
    try {
      return await _method.invokeMethod<bool>('isEnabled') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<void> openAccessibilitySettings() async {
    if (!isAndroid) return;
    try {
      await _method.invokeMethod<void>('openSettings');
    } on PlatformException {
      // Nothing to do: the settings page is not ours to open right now.
    }
  }

  static Future<List<SwipeEntry>> recent() async {
    if (!isAndroid) return demoLog;
    try {
      final raw = await _method.invokeMethod<List<dynamic>>('recent');
      return _parseList(raw);
    } on PlatformException {
      return const <SwipeEntry>[];
    }
  }

  static Stream<List<SwipeEntry>> get logStream {
    if (!isAndroid) return const Stream<List<SwipeEntry>>.empty();
    return _log.receiveBroadcastStream().map(_parseList);
  }

  static List<SwipeEntry> _parseList(dynamic raw) {
    if (raw is! List) return const <SwipeEntry>[];
    return raw.whereType<Map<dynamic, dynamic>>().map((item) {
      return SwipeEntry(
        actionFromName(item['action'] as String?),
        DateTime.fromMillisecondsSinceEpoch((item['at'] as num?)?.toInt() ?? 0),
      );
    }).toList();
  }

  static List<SwipeEntry> get demoLog {
    final now = DateTime.now();
    return <SwipeEntry>[
      SwipeEntry(SwipeAction.swipeUp, now.subtract(const Duration(seconds: 24))),
      SwipeEntry(SwipeAction.tapCenter, now.subtract(const Duration(minutes: 3, seconds: 8))),
      SwipeEntry(SwipeAction.back, now.subtract(const Duration(minutes: 6, seconds: 41))),
      SwipeEntry(SwipeAction.swipeUp, now.subtract(const Duration(minutes: 9, seconds: 2))),
    ];
  }
}
