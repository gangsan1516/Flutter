import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// 앱을 켤 때 한 번 나오는 인트로.
///
/// 첫 프레임은 스플래시(하늘색 + 가운데 로고)와 똑같이 그려서 끊김 없이 이어진다.
/// 주인공이 폴짝 뛰었다가 꽈당 넘어지고, 제목이 떨어진 뒤 사라지며 게임 화면을 보여 준다.
/// 화면을 누르면 바로 건너뛴다.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key, required this.onDone});

  /// 인트로가 다 사라졌을 때 한 번 불린다.
  final VoidCallback onDone;

  /// 인트로 전체 길이.
  static const total = Duration(milliseconds: 2600);

  /// 스플래시와 같은 배경색.
  static const sky = Color(0xFF2FB4C4);

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: IntroScreen.total)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) _finish();
    })
    ..forward();

  bool _done = false;

  void _finish() {
    if (_done) return;
    _done = true;
    widget.onDone();
  }

  /// 누르면 사라지는 단계(0.85)로 바로 넘어간다.
  void _skip() {
    if (_c.value < _fadeStart) _c.forward(from: _fadeStart);
  }

  static const _fadeStart = 0.85;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// t 안에서 [a, b] 구간의 진행도(0~1).
  static double _seg(double t, double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _skip,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          final size = MediaQuery.sizeOf(context);
          final unit = math.min(size.width / 800, size.height / 450); // 게임과 같은 기준(450 높이)
          final logo = 180 * unit;

          // 1) 폴짝 뛰었다가(0.12~0.30) 떨어져서(0.30~0.40) 꽈당, 살짝 튕긴다(0.40~0.52).
          final up = Curves.easeOut.transform(_seg(t, 0.12, 0.30));
          final down = Curves.easeIn.transform(_seg(t, 0.30, 0.40));
          final bounce = math.sin(_seg(t, 0.40, 0.52) * math.pi);
          final hop = -70 * unit * (up - down) - 14 * unit * bounce;
          final spin = -0.9 * up + 0.9 * down - 0.35 * Curves.easeOut.transform(_seg(t, 0.40, 0.52));
          final squash = 1 - 0.18 * math.sin(_seg(t, 0.40, 0.48) * math.pi);
          // 로고는 뛰고 나서 조금 위로 올라가 제목 자리를 비운다.
          final lift = -55 * unit * Curves.easeInOut.transform(_seg(t, 0.45, 0.62));

          // 2) "꽈당!" 글자가 튀어나왔다 사라진다.
          final bangIn = Curves.elasticOut.transform(_seg(t, 0.40, 0.55));
          final bangOut = _seg(t, 0.58, 0.68);

          // 3) 제목이 통통 튀며 커지고 땅이 올라온다.
          final titleIn = _seg(t, 0.56, 0.74);
          final title = Curves.elasticOut.transform(titleIn);
          final ground = Curves.easeOut.transform(_seg(t, 0.42, 0.62));
          final credit = _seg(t, 0.66, 0.78);

          // 4) 전체가 사라지며 게임 화면이 드러난다.
          final fade = 1 - Curves.easeIn.transform(_seg(t, _fadeStart, 1));

          return Opacity(
            opacity: fade,
            child: ColoredBox(
              color: IntroScreen.sky,
              child: Stack(
                children: [
                  Positioned.fill(child: CustomPaint(painter: _GroundPainter(ground, unit))),
                  Center(
                    child: Transform.translate(
                      offset: Offset(0, hop + lift),
                      child: Transform.rotate(
                        angle: spin,
                        child: Transform.scale(
                          scaleX: 2 - squash,
                          scaleY: squash,
                          child: Image.asset('assets/branding/logo.png', width: logo, height: logo),
                        ),
                      ),
                    ),
                  ),
                  if (bangIn > 0 && bangOut < 1)
                    Align(
                      alignment: const Alignment(0.42, -0.22),
                      child: Opacity(
                        opacity: 1 - bangOut,
                        child: Transform.rotate(
                          angle: 0.18,
                          child: Transform.scale(
                            scale: bangIn,
                            child: _OutlinedText('꽈당!', size: 46 * unit, fill: const Color(0xFFFFD23F)),
                          ),
                        ),
                      ),
                    ),
                  if (titleIn > 0)
                    Align(
                      alignment: const Alignment(0, 0.45),
                      child: Transform.scale(
                        scale: title,
                        child: _OutlinedText('꽈당런', size: 84 * unit, fill: Colors.white),
                      ),
                    ),
                  if (credit > 0)
                    Align(
                      alignment: const Alignment(0, 0.92),
                      child: Opacity(
                        opacity: credit,
                        child: Text(
                          'SANJUNIOR',
                          style: TextStyle(
                            fontFamily: 'Jua',
                            fontSize: 18 * unit,
                            letterSpacing: 6 * unit,
                            color: Colors.white.withValues(alpha: 0.85),
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 진한 테두리가 있는 글자(게임 HUD와 같은 느낌).
class _OutlinedText extends StatelessWidget {
  const _OutlinedText(this.text, {required this.size, required this.fill});
  final String text;
  final double size;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    TextStyle style(Paint? fg, Color? color) => TextStyle(
          fontFamily: 'Jua',
          fontSize: size,
          height: 1,
          foreground: fg,
          color: color,
          decoration: TextDecoration.none,
        );
    return Stack(
      children: [
        Text(
          text,
          style: style(
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = size * 0.14
              ..strokeJoin = StrokeJoin.round
              ..color = const Color(0xFF24142B),
            null,
          ),
        ),
        Text(text, style: style(null, fill)),
      ],
    );
  }
}

/// 아래에서 올라오는 풀밭과 흙(게임의 햇살 들판 색).
class _GroundPainter extends CustomPainter {
  _GroundPainter(this.progress, this.unit);
  final double progress;
  final double unit;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final h = 70 * unit;
    final top = size.height - h * progress;
    canvas.drawRect(Rect.fromLTWH(0, top, size.width, h), Paint()..color = const Color(0xFF8A5A3B));
    canvas.drawRect(Rect.fromLTWH(0, top, size.width, 12 * unit), Paint()..color = const Color(0xFF6CC24A));
  }

  @override
  bool shouldRepaint(_GroundPainter old) => old.progress != progress || old.unit != unit;
}
