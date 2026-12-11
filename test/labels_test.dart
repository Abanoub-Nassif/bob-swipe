import 'package:flutter_test/flutter_test.dart';
import 'package:bob_swipe/swipe_bridge.dart';

void main() {
  test('service action names map to the three mapped gestures', () {
    expect(actionFromName('SWIPE_UP'), SwipeAction.swipeUp);
    expect(actionFromName('TAP_CENTER'), SwipeAction.tapCenter);
    expect(actionFromName('BACK'), SwipeAction.back);
    expect(actionFromName('something-else'), SwipeAction.unknown);
  });

  test('every action has an Arabic label', () {
    expect(actionLabel(SwipeAction.swipeUp), 'سحب لأعلى');
    expect(actionLabel(SwipeAction.tapCenter), 'دبل تاتش في النص');
    expect(actionLabel(SwipeAction.back), 'رجوع');
  });
}
