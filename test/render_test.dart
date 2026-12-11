// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bob_swipe/main.dart';
import 'package:bob_swipe/swipe_bridge.dart';

Future<void> _loadFonts() async {
  final loader = FontLoader('NotoKufiArabic');
  for (final weight in [400, 500, 600, 700]) {
    loader.addFont(rootBundle.load('assets/fonts/NotoKufiArabic-$weight.ttf'));
  }
  await loader.load();
}

void main() {
  setUpAll(_loadFonts);

  Future<void> render(WidgetTester tester, bool enabled, List<SwipeEntry> entries, String name) async {
    tester.view.physicalSize = const Size(824, 1830); // 412 x 915 at dpr 2
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: SwipeColors.bg,
          fontFamily: kFont,
        ),
        builder: (context, child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        home: HomeView(enabled: enabled, entries: entries, onTap: () {}),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await expectLater(
      find.byType(HomeView),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  testWidgets('service on', (tester) async {
    final now = DateTime(2026, 12, 11, 21, 42);
    await render(tester, true, [
      SwipeEntry(SwipeAction.swipeUp, now),
      SwipeEntry(SwipeAction.tapCenter, now.subtract(const Duration(minutes: 2, seconds: 14))),
      SwipeEntry(SwipeAction.back, now.subtract(const Duration(minutes: 5, seconds: 3))),
      SwipeEntry(SwipeAction.swipeUp, now.subtract(const Duration(minutes: 8, seconds: 47))),
    ], 'home_on');
  });

  testWidgets('service off', (tester) async {
    await render(tester, false, const [], 'home_off');
  });
}
