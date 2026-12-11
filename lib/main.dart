import 'dart:async';
import 'dart:ui';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'swipe_bridge.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: SwipeColors.bg,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  runApp(const BobSwipeApp());
}

class SwipeColors {
  static const bg = Color(0xFF07050B);
  static const glass = Color(0x0FFFFFFF);
  static const glassStrong = Color(0x16FFFFFF);
  static const stroke = Color(0x14FFFFFF);
  static const accent = Color(0xFF9B7BFF);
  static const accentDeep = Color(0xFF6C4BF0);
  static const text = Color(0xFFF5F1FF);
  static const textSoft = Color(0xFFA79FB8);
  static const textFaint = Color(0xFF6B6379);
  static const live = Color(0xFF5FE0A8);
}

const String kFont = 'NotoKufiArabic';

class BobSwipeApp extends StatelessWidget {
  const BobSwipeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'بوب سفايب',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: SwipeColors.bg,
        fontFamily: kFont,
        colorScheme: const ColorScheme.dark(
          primary: SwipeColors.accent,
          surface: SwipeColors.bg,
        ),
        textSelectionTheme: const TextSelectionThemeData(
          cursorColor: SwipeColors.accent,
        ),
      ),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  bool _enabled = false;
  List<SwipeEntry> _entries = const <SwipeEntry>[];
  Timer? _poll;
  StreamSubscription<List<SwipeEntry>>? _sub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshStatus();
    _entries = SwipeBridge.demo ? SwipeBridge.demoLog : const <SwipeEntry>[];
    SwipeBridge.recent().then((value) {
      if (mounted && value.isNotEmpty) setState(() => _entries = value);
    });
    _sub = SwipeBridge.logStream.listen((entries) {
      if (mounted) setState(() => _entries = entries);
    });
    _poll = Timer.periodic(const Duration(milliseconds: 1200), (_) => _refreshStatus());
  }

  Future<void> _refreshStatus() async {
    final enabled = await SwipeBridge.isEnabled();
    if (mounted && enabled != _enabled) setState(() => _enabled = enabled);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshStatus();
  }

  @override
  void dispose() {
    _poll?.cancel();
    _sub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return HomeView(
      enabled: _enabled,
      entries: _entries,
      onTap: () async {
        await SwipeBridge.openAccessibilitySettings();
        await _refreshStatus();
      },
    );
  }
}

class HomeView extends StatelessWidget {
  const HomeView({
    super.key,
    required this.enabled,
    required this.entries,
    required this.onTap,
  });

  final bool enabled;
  final List<SwipeEntry> entries;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const _Backdrop(),
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _Header(),
                  const SizedBox(height: 26),
                  _StatusPanel(enabled: enabled, onTap: onTap),
                  const SizedBox(height: 28),
                  const _SectionLabel('البصمة بتعمل إيه'),
                  const SizedBox(height: 12),
                  const _MappingPanel(),
                  const SizedBox(height: 28),
                  _LogPanel(entries: entries),
                  const SizedBox(height: 18),
                  const Text(
                    'كل حاجة على الجهاز. مفيش إنترنت ولا تتبع.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: kFont,
                      fontSize: 10.5,
                      height: 1.5,
                      color: SwipeColors.textFaint,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Backdrop extends StatelessWidget {
  const _Backdrop();

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0C0813), SwipeColors.bg, Color(0xFF050409)],
            stops: [0.0, 0.45, 1.0],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -120,
              right: -80,
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [
                    SwipeColors.accentDeep.withValues(alpha: 0.22),
                    SwipeColors.accentDeep.withValues(alpha: 0.0),
                  ]),
                ),
              ),
            ),
            Positioned(
              bottom: -140,
              left: -100,
              child: Container(
                width: 320,
                height: 320,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [
                    const Color(0xFF2B1E6B).withValues(alpha: 0.35),
                    const Color(0xFF2B1E6B).withValues(alpha: 0.0),
                  ]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: const LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [Color(0xFF9B7BFF), Color(0xFF5B39D6)],
            ),
            boxShadow: [
              BoxShadow(
                color: SwipeColors.accentDeep.withValues(alpha: 0.35),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Padding(
            padding: EdgeInsets.all(10),
            child: CustomPaint(painter: _FingerprintPainter()),
          ),
        ),
        const SizedBox(width: 13),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'بوب سفايب',
              style: TextStyle(
                fontFamily: kFont,
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: SwipeColors.text,
                height: 1.2,
              ),
            ),
            SizedBox(height: 3),
            Text(
              'زر البصمة في كل التطبيقات',
              style: TextStyle(
                fontFamily: kFont,
                fontSize: 11,
                color: SwipeColors.textFaint,
                height: 1.2,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatusPanel extends StatelessWidget {
  const _StatusPanel({required this.enabled, required this.onTap});

  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _Glass(
      radius: 28,
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _StatusOrb(on: enabled),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'الخدمة',
                      style: TextStyle(
                        fontFamily: kFont,
                        fontSize: 11.5,
                        color: SwipeColors.textFaint,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      enabled ? 'شغالة' : 'مقفولة',
                      style: TextStyle(
                        fontFamily: kFont,
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                        color: enabled ? SwipeColors.text : SwipeColors.textSoft,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            enabled
                ? 'كل لمسة على البصمة بتبقى زر، جوه أي تطبيق.'
                : 'فعّل خدمة الوصول عشان البصمة تشتغل بره التطبيق.',
            style: const TextStyle(
              fontFamily: kFont,
              fontSize: 12.5,
              height: 1.7,
              color: SwipeColors.textSoft,
            ),
          ),
          if (!enabled) ...[
            const SizedBox(height: 10),
            Row(
              children: const [
                _StepDot(),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'الإعدادات ← إمكانية الوصول ← بوب سفايب ← تشغيل',
                    style: TextStyle(
                      fontFamily: kFont,
                      fontSize: 11,
                      height: 1.6,
                      color: SwipeColors.textFaint,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 20),
          _PrimaryButton(
            label: enabled ? 'إعدادات الوصول' : 'شغّل الخدمة',
            filled: !enabled,
            onTap: onTap,
          ),
        ],
      ),
    );
  }
}

class _StatusOrb extends StatefulWidget {
  const _StatusOrb({required this.on});

  final bool on;

  @override
  State<_StatusOrb> createState() => _StatusOrbState();
}

class _StatusOrbState extends State<_StatusOrb> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.on ? SwipeColors.live : SwipeColors.textFaint;
    return SizedBox(
      width: 66,
      height: 66,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = widget.on ? _controller.value : 0.0;
          return Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 66,
                height: 66,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: 0.08),
                ),
              ),
              if (widget.on)
                Container(
                  width: 40 + 24 * t,
                  height: 40 + 24 * t,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: color.withValues(alpha: 0.22 * (1 - t)),
                      width: 1.2,
                    ),
                  ),
                ),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: widget.on ? 0.16 : 0.10),
                  border: Border.all(color: color.withValues(alpha: 0.55), width: 1.2),
                ),
                child: Center(
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color,
                      boxShadow: widget.on
                          ? [
                              BoxShadow(
                                color: color.withValues(alpha: 0.7),
                                blurRadius: 12,
                                spreadRadius: 1,
                              ),
                            ]
                          : null,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({required this.label, required this.filled, required this.onTap});

  final String label;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        splashColor: SwipeColors.accent.withValues(alpha: 0.18),
        highlightColor: Colors.transparent,
        child: Container(
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: filled ? SwipeColors.accent : SwipeColors.glassStrong,
            border: Border.all(
              color: filled ? Colors.transparent : SwipeColors.stroke,
            ),
            boxShadow: filled
                ? [
                    BoxShadow(
                      color: SwipeColors.accentDeep.withValues(alpha: 0.45),
                      blurRadius: 22,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: kFont,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: filled ? const Color(0xFF120A24) : SwipeColors.text,
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: kFont,
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: SwipeColors.textFaint,
          height: 1.2,
        ),
      ),
    );
  }
}

class _MappingPanel extends StatelessWidget {
  const _MappingPanel();

  @override
  Widget build(BuildContext context) {
    return _Glass(
      radius: 24,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        children: const [
          _MappingRow(
            glyph: _GlyphKind.swipe,
            title: 'ضغطة قصيرة',
            detail: 'سحب لأعلى — الفيديو اللي بعده',
          ),
          _Divider(),
          _MappingRow(
            glyph: _GlyphKind.tap,
            title: 'ضغطتين',
            detail: 'دبل تاتش في نص الشاشة — لايك أو فتح لينك',
          ),
          _Divider(),
          _MappingRow(
            glyph: _GlyphKind.hold,
            title: 'ضغطة طويلة',
            detail: 'رجوع',
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Container(height: 1, color: const Color(0x0FFFFFFF)),
    );
  }
}

enum _GlyphKind { swipe, tap, hold }

class _MappingRow extends StatelessWidget {
  const _MappingRow({required this.glyph, required this.title, required this.detail});

  final _GlyphKind glyph;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              color: SwipeColors.accent.withValues(alpha: 0.09),
              border: Border.all(color: SwipeColors.accent.withValues(alpha: 0.14)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(11),
              child: CustomPaint(painter: _GlyphPainter(glyph)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: kFont,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: SwipeColors.text,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  detail,
                  style: const TextStyle(
                    fontFamily: kFont,
                    fontSize: 11.5,
                    height: 1.55,
                    color: SwipeColors.textSoft,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LogPanel extends StatelessWidget {
  const _LogPanel({required this.entries});

  final List<SwipeEntry> entries;

  static String _time(DateTime at) {
    final hour = at.hour % 12 == 0 ? 12 : at.hour % 12;
    final minute = at.minute.toString().padLeft(2, '0');
    final suffix = at.hour < 12 ? 'ص' : 'م';
    return '$hour:$minute $suffix';
  }

  @override
  Widget build(BuildContext context) {
    final shown = entries.take(4).toList();
    return _Glass(
      radius: 24,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text(
                'آخر الحركات',
                style: TextStyle(
                  fontFamily: kFont,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: SwipeColors.textFaint,
                  height: 1.2,
                ),
              ),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 12),
          if (shown.isEmpty)
            const Text(
              'لسه مفيش حركات. جرّب البصمة.',
              style: TextStyle(
                fontFamily: kFont,
                fontSize: 12,
                height: 1.6,
                color: SwipeColors.textFaint,
              ),
            )
          else
            ...shown.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: Row(
                  children: [
                    Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: SwipeColors.accent.withValues(alpha: 0.75),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        actionLabel(entry.action),
                        style: const TextStyle(
                          fontFamily: kFont,
                          fontSize: 12,
                          height: 1.3,
                          color: SwipeColors.textSoft,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _time(entry.at),
                      style: const TextStyle(
                        fontFamily: kFont,
                        fontSize: 10.5,
                        height: 1.2,
                        color: SwipeColors.textFaint,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 5,
      height: 5,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: SwipeColors.accent.withValues(alpha: 0.6),
      ),
    );
  }
}

class _Glass extends StatelessWidget {
  const _Glass({required this.child, required this.radius, required this.padding});

  final Widget child;
  final double radius;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            color: SwipeColors.glass,
            border: Border.all(color: SwipeColors.stroke),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _FingerprintPainter extends CustomPainter {
  const _FingerprintPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h * 0.52);
    final paint = Paint()
      ..color = const Color(0xFF1A0B33)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.075
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 3; i++) {
      final radius = w * (0.14 + i * 0.14);
      final rect = Rect.fromCenter(center: center, width: radius * 2, height: radius * 2.3);
      canvas.drawArc(rect, -1.15, 3.4, false, paint);
    }
    final line = Path()
      ..moveTo(w * 0.5, h * 0.28)
      ..lineTo(w * 0.5, h * 0.72);
    canvas.drawPath(line, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.kind);

  final _GlyphKind kind;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = SwipeColors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.1
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = SwipeColors.accent;

    switch (kind) {
      case _GlyphKind.swipe:
        final path = Path()
          ..moveTo(w * 0.5, h * 0.78)
          ..lineTo(w * 0.5, h * 0.26);
        canvas.drawPath(path, stroke);
        final head = Path()
          ..moveTo(w * 0.26, h * 0.46)
          ..lineTo(w * 0.5, h * 0.22)
          ..lineTo(w * 0.74, h * 0.46);
        canvas.drawPath(head, stroke);
        canvas.drawCircle(Offset(w * 0.5, h * 0.92), w * 0.075, fill);
        break;
      case _GlyphKind.tap:
        canvas.drawCircle(Offset(w * 0.5, h * 0.5), w * 0.16, fill);
        canvas.drawCircle(Offset(w * 0.5, h * 0.5), w * 0.34, stroke..color = SwipeColors.accent.withValues(alpha: 0.55));
        canvas.drawCircle(Offset(w * 0.5, h * 0.5), w * 0.48, stroke..color = SwipeColors.accent.withValues(alpha: 0.25));
        break;
      case _GlyphKind.hold:
        canvas.drawCircle(Offset(w * 0.22, h * 0.5), w * 0.11, fill);
        final chevron = Path()
          ..moveTo(w * 0.42, h * 0.24)
          ..lineTo(w * 0.66, h * 0.5)
          ..lineTo(w * 0.42, h * 0.76);
        canvas.drawPath(chevron, stroke);
        final tail = Path()
          ..moveTo(w * 0.66, h * 0.5)
          ..lineTo(w * 0.9, h * 0.5);
        canvas.drawPath(tail, stroke);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _GlyphPainter oldDelegate) => oldDelegate.kind != kind;
}
