/// RunWorld를 캔버스에 그린다. 시제품의 draw 함수들을 옮겼다.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../domain/catalog.dart';
import '../domain/records.dart';
import '../domain/run_world.dart';

const _ink = Color(0xFF24142B);
const _yellow = Color(0xFFFFD23F);
const _orange = Color(0xFFFF8A2A);
const _red = Color(0xFFE2453C);
const _white = Color(0xFFFFFFFF);
const _soft = Color(0xFFD9C3D6);
const _mint = Color(0xFF8FF0B0);

Color _c(int rgb) => Color(0xFF000000 | rgb);

class WorldPainter {
  WorldPainter(this.w, this.records);

  final RunWorld w;
  final Records records;
  final math.Random _jitter = math.Random();

  /// 마지막 판 결과(죽음 화면용).
  RunOutcome? outcome;

  final Map<String, TextPainter> _textCache = {};

  /// 화면 크기(px)에 맞춰 그린다. 세로 450을 기준으로 맞추고 남는 가로는 앞쪽을 더 보여 준다.
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width / viewW, size.height / viewH);
    final vw = size.width / scale, vh = size.height / scale;
    final top = (vh - viewH) / 2; // 위아래 남는 높이는 반씩 하늘과 땅으로
    w.viewWidth = vw;
    canvas.save();
    canvas.scale(scale);
    canvas.translate(0, top);
    _paintWorld(canvas, vw, top, vh);
    canvas.restore();
  }

  Color _tc(int Function(Biome) key) {
    final cur = key(biomes[w.biomeI]);
    if (w.biomeFade >= 1) return _c(cur);
    return Color.lerp(_c(key(biomes[w.biomePrev])), _c(cur), w.biomeFade)!;
  }

  void _circle(Canvas c, double x, double y, double r, Color col) =>
      c.drawCircle(Offset(x, y), r, Paint()..color = col);

  void _hills(Canvas c, double vw, double off, double base, Color col, double amp, double f, double bottom) {
    final path = Path()..moveTo(0, bottom);
    for (double x = 0; x <= vw + 16; x += 16) {
      path.lineTo(x, base - amp * (0.6 + 0.4 * math.sin((x + off) * f) * math.sin((x + off) * f * 0.37 + 1)));
    }
    path
      ..lineTo(vw + 16, bottom)
      ..close();
    c.drawPath(path, Paint()..color = col);
  }

  void text(Canvas c, String s, double x, double y, double size, Color col, {TextAlign align = TextAlign.left, double alpha = 1}) {
    if (s.isEmpty) return;
    final key = '$s|$size|${col.toARGB32()}';
    final cached = _textCache[key];
    final TextPainter fill;
    final TextPainter stroke;
    if (cached != null) {
      fill = cached;
      stroke = _textCache['$key|s']!;
    } else {
      if (_textCache.length > 200) _textCache.clear();
      TextPainter make(Paint? fg) => TextPainter(
            text: TextSpan(
              text: s,
              style: TextStyle(
                fontFamily: 'Jua',
                fontSize: size,
                color: fg == null ? col : null,
                foreground: fg,
                height: 1,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
      fill = make(null);
      stroke = make(Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(3, size / 6)
        ..strokeJoin = StrokeJoin.round
        ..color = _ink);
      _textCache[key] = fill;
      _textCache['$key|s'] = stroke;
    }
    final dx = switch (align) {
      TextAlign.center => x - fill.width / 2,
      TextAlign.right => x - fill.width,
      _ => x,
    };
    final o = Offset(dx, y - fill.height / 2);
    if (alpha < 1) c.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, alpha.clamp(0, 1)));
    stroke.paint(c, o);
    fill.paint(c, o);
    if (alpha < 1) c.restore();
  }

  void _paintWorld(Canvas c, double vw, double top, double vh) {
    // 첫 화면에서는 titleX만큼 배경을 흘려 달리는 것처럼 보이게 한다.
    final title = w.phase == Phase.title;
    final camX = title ? w.titleX : w.camX, t = w.t;
    final bottom = vh - top + 60;
    c.save();
    if (w.shake > 0) c.translate((_jitter.nextDouble() - 0.5) * w.shake, (_jitter.nextDouble() - 0.5) * w.shake);

    // 하늘
    final skyRect = Rect.fromLTRB(-30, -top - 30, vw + 30, bottom);
    c.drawRect(
      skyRect,
      Paint()
        ..shader = ui.Gradient.linear(const Offset(0, 0), const Offset(0, viewH),
            [_tc((b) => b.sky.$1), _tc((b) => b.sky.$2)]),
    );
    for (final (th, a) in [(biomes[w.biomePrev], 1 - w.biomeFade), (biomes[w.biomeI], w.biomeFade)]) {
      if (a <= 0) continue;
      final al = a.clamp(0.0, 1.0);
      if (th.stars) {
        for (var i = 0; i < 40; i++) {
          final sx = ((i * 197 - camX * 0.03) % vw + vw) % vw, sy = ((i * 71) % 230).toDouble();
          if (math.sin(t * 3 + i) > -0.6) c.drawRect(Rect.fromLTWH(sx, sy, 2, 2), Paint()..color = _white.withValues(alpha: al));
        }
      }
      if (th.sun != null) {
        _circle(c, vw - 150, th.sunY, th.sunR, _c(th.sun!).withValues(alpha: al));
        if (th.stars) _circle(c, vw - 138, th.sunY - 6, th.sunR * 0.8, _c(th.sky.$1).withValues(alpha: al));
      }
      if (th.embers) {
        for (var i = 0; i < 26; i++) {
          final sx = ((i * 131 - camX * 0.2) % vw + vw) % vw, sy = viewH - ((t * 40 + i * 53) % viewH);
          _circle(c, sx, sy, 2, const Color(0xFFFFB347).withValues(alpha: al));
        }
      }
    }
    _hills(c, vw, camX * 0.12, 292, _tc((b) => b.far), 70, 0.005, bottom);
    _hills(c, vw, camX * 0.3, 330, _tc((b) => b.near), 48, 0.011, bottom);
    c.drawRect(Rect.fromLTRB(-30, groundY + 46, vw + 30, bottom), Paint()..color = _tc((b) => b.deep));

    bool visible(Ent e) {
      final x = e.x - camX;
      return !(x > vw + 80 || x + e.w < -80);
    }

    if (title) {
      // 함정 없는 평평한 땅만 끝없이 흘러간다.
      _ground(c, Ent(EntKind.ground, x: camX - 100, w: vw + 300), bottom, camX);
    } else {
      for (final e in w.ents) {
        if (e.kind == EntKind.ground && visible(e)) _ground(c, e, bottom, camX);
      }
    }
    for (final e in w.ents) {
      if (title || !visible(e)) continue;
      switch (e.kind) {
        case EntKind.crate:
          _crate(c, e);
        case EntKind.floatCrate:
          _float(c, e);
        case EntKind.spikes:
          _spikes(c, e);
        case EntKind.drop:
          _drop(c, e);
        case EntKind.coin:
          _coin(c, e);
        case EntKind.pillar:
          _pillar(c, e);
        case EntKind.bird:
          _bird(c, e);
        default:
          break;
      }
    }
    _player(c);

    final snowNow = biomes[w.biomeI].snow, snowPrev = biomes[w.biomePrev].snow && w.biomeFade < 1;
    if (snowNow || snowPrev) {
      final a = snowNow ? w.biomeFade : 1 - w.biomeFade;
      final paint = Paint()..color = _white.withValues(alpha: a.clamp(0, 1));
      for (var i = 0; i < 50; i++) {
        final sx = ((i * 173 - camX * 0.5 + math.sin(t + i) * 20) % vw + vw) % vw, sy = (t * 60 + i * 97) % viewH;
        c.drawCircle(Offset(sx, sy), 2.2, paint);
      }
    }
    for (final q in w.pops) {
      text(c, '!', q.x, q.y - (0.5 - q.life) * 40, 34, _red, align: TextAlign.center, alpha: math.min(1, q.life / 0.2));
    }
    for (final q in w.parts) {
      _circle(c, q.x, q.y, q.r, _c(q.color).withValues(alpha: math.max(0, q.life / q.max)));
    }
    c.restore();

    // 정전: 캐릭터 둘레만 보인다.
    if (w.dark > 0) {
      final a = math.min(1.0, math.min((1.8 - w.dark) / 0.12, w.dark / 0.25));
      final center = Offset(playerX, w.p.y - 18);
      c.drawRect(
        Rect.fromLTRB(-30, -top - 30, vw + 30, bottom),
        Paint()
          ..shader = ui.Gradient.radial(center, 190, [const Color(0x000A0512), Color.fromRGBO(10, 5, 18, 0.97 * a)],
              [70 / 190, 1]),
      );
    }

    _hud(c, vw);
  }

  void _hud(Canvas c, double vw) {
    final best = records.best;
    if (w.phase != Phase.title) {
      text(c, '${w.meters}m', 22, 30, 30, _white);
      _circle(c, 30, 66, 9, _yellow);
      text(c, '${w.coins}', 46, 67, 22, _white);
      text(c, '최고 $best', vw - 22, 30, 24, _white, align: TextAlign.right);
    }
    final cx = vw / 2;
    if (w.banner > 0 && w.phase == Phase.play) {
      final a = math.min(1.0, math.min(w.banner / 0.4, (2.6 - w.banner) / 0.2));
      text(c, '${(w.meters ~/ 1000) * 1000}m 돌파!', cx, 96, 40, _yellow, align: TextAlign.center, alpha: a);
      text(c, biomes[w.biomeI].name, cx, 140, 28, _white, align: TextAlign.center, alpha: a);
    }
    if (w.phase == Phase.title) {
      c.drawRRect(RRect.fromLTRBR(cx - 230, 110, cx + 230, 300, const Radius.circular(22)),
          Paint()..color = const Color.fromRGBO(36, 20, 43, 0.72));
      text(c, '꽈당런', cx, 160, 58, _orange, align: TextAlign.center);
      text(c, '화면을 탭해서 시작', cx, 222, 24, _white, align: TextAlign.center);
      text(c, '최고 기록 $best', cx, 262, 20, _yellow, align: TextAlign.center);
    }
    if (w.phase == Phase.dead) {
      final k = math.min(1.0, w.deadT / 0.2);
      c.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, k));
      c.drawRRect(RRect.fromLTRBR(cx - 250, 70, cx + 250, 340, const Radius.circular(22)),
          Paint()..color = const Color.fromRGBO(36, 20, 43, 0.82));
      final o = outcome;
      text(c, w.cause.name, cx, 110, 26, _yellow, align: TextAlign.center);
      text(c, w.line, cx, 158, 36, _white, align: TextAlign.center);
      text(c, '점수 ${w.score}', cx, 212, 26, _white, align: TextAlign.center);
      final nb = o?.newBest ?? false;
      text(c, nb ? '최고 기록 갱신!' : '최고 $best', cx, 248, 20, nb ? _orange : _soft, align: TextAlign.center);
      final extra = [
        if (o?.newDex ?? false) '함정 도감 등록!',
        if ((o?.rankPos ?? 0) > 0) '${records.nick} 랭킹 ${o!.rankPos}위!',
      ].join('     ');
      text(c, extra, cx, 280, 20, _mint, align: TextAlign.center);
      if (w.deadT > 0.45) text(c, '탭해서 다시 달리기', cx, 316, 20, _white, align: TextAlign.center);
      c.restore();
    }
  }

  // ---------- 물건 그리기 ----------

  void _ground(Canvas c, Ent e, double bottom, double camX) {
    final x = e.x - camX, y = groundY + e.dy;
    final ox = (e.crumble && e.state == 1) ? math.sin(w.t * 90) * 3.5 : 0.0;
    // 조각 사이에 실금이 보이지 않게 1px 겹친다.
    c.drawRect(Rect.fromLTWH(x + ox, y, e.w + 1, bottom - y + 60), Paint()..color = _tc((b) => b.dirt));
    c.drawRect(Rect.fromLTWH(x + ox, y, e.w + 1, 11), Paint()..color = _tc((b) => b.grass));
    final dot = Paint()..color = _tc((b) => b.dot);
    for (var i = ((e.x / 70).floor() * 70) - e.x + 20; i < e.w - 10; i += 70) {
      c.drawRect(Rect.fromLTWH(x + ox + i, y + 34, 18, 6), dot);
    }
    if (e.crumble && e.state > 0) {
      final b = x + ox;
      final path = Path()
        ..moveTo(b + 30, y + 2)
        ..lineTo(b + 44, y + 20)
        ..lineTo(b + 36, y + 34)
        ..lineTo(b + 52, y + 58)
        ..moveTo(b + 92, y + 2)
        ..lineTo(b + 82, y + 18)
        ..lineTo(b + 100, y + 30)
        ..lineTo(b + 94, y + 50)
        ..moveTo(b + 118, y + 8)
        ..lineTo(b + 130, y + 24);
      c.drawPath(path, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = const Color(0xFF4A2A1A));
    }
  }

  void _crateTile(Canvas c, double x, double y) {
    c.drawRRect(RRect.fromLTRBR(x, y, x + 34, y + 34, const Radius.circular(4)), Paint()..color = const Color(0xFFC98A4B));
    final s = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = const Color(0xFF7B4A22);
    c.drawRect(Rect.fromLTWH(x + 3, y + 3, 28, 28), s);
    c.drawLine(Offset(x + 4, y + 4), Offset(x + 30, y + 30), s);
  }

  void _crate(Canvas c, Ent e) {
    for (double cx = 0; cx < e.w - 1; cx += 34) {
      for (double cy = 34; cy <= e.h; cy += 34) {
        _crateTile(c, e.x - w.camX + cx, groundY - cy);
      }
    }
  }

  void _float(Canvas c, Ent e) {
    final x = e.x - w.camX, bob = e.up ? math.sin(w.t * 6 + e.x) * 2 : 0.0, y = groundY - 34 - e.lift + bob;
    if (e.up) {
      final f = math.sin(w.t * 40) * 6;
      final p = Paint()..color = _white;
      c.drawPath(Path()
        ..moveTo(x + 2, y + 10)
        ..lineTo(x - 16, y + 2 - f)
        ..lineTo(x - 10, y + 16)
        ..close(), p);
      c.drawPath(Path()
        ..moveTo(x + 32, y + 10)
        ..lineTo(x + 50, y + 2 - f)
        ..lineTo(x + 44, y + 16)
        ..close(), p);
    }
    _crateTile(c, x, y);
  }

  void _spikes(Canvas c, Ent e) {
    if (e.h < 2) return;
    final x = e.x - w.camX;
    final fill = Paint()..color = const Color(0xFFE8EEF2);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xFF3A3F4A);
    for (var i = 0; i < 4; i++) {
      final sx = x + 2 + i * 14;
      final path = Path()
        ..moveTo(sx, groundY)
        ..lineTo(sx + 7, groundY - e.h)
        ..lineTo(sx + 14, groundY)
        ..close();
      c.drawPath(path, fill);
      c.drawPath(path, line);
    }
  }

  void _drop(Canvas c, Ent e) {
    if (e.state < 2) return;
    final x = e.x - w.camX, y = e.y;
    c.drawRRect(RRect.fromLTRBR(x, y, x + 50, y + 50, const Radius.circular(6)), Paint()..color = const Color(0xFF6D7280));
    c.drawRect(Rect.fromLTWH(x + 4, y + 36, 42, 8), Paint()..color = const Color(0xFF585C68));
    _circle(c, x + 16, y + 20, 6, _white);
    _circle(c, x + 34, y + 20, 6, _white);
    const dk = Color(0xFF1A1A22);
    _circle(c, x + 17, y + 22, 3, dk);
    _circle(c, x + 33, y + 22, 3, dk);
    final s = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = dk;
    c.drawLine(Offset(x + 8, y + 10), Offset(x + 22, y + 14), s);
    c.drawLine(Offset(x + 42, y + 10), Offset(x + 28, y + 14), s);
  }

  void _coin(Canvas c, Ent e) {
    if (e.taken) return;
    final x = e.x - w.camX, y = e.y + math.sin(w.t * 4 + e.ph) * 2;
    if (e.bad) {
      final path = Path();
      for (var i = 0; i < 16; i++) {
        final a = i / 16 * math.pi * 2 + w.t * 6, r = i.isOdd ? e.r : e.r * 0.72;
        final px = x + math.cos(a) * r, py = y + math.sin(a) * r;
        i == 0 ? path.moveTo(px, py) : path.lineTo(px, py);
      }
      c.drawPath(path..close(), Paint()..color = _red);
      c.drawPath(
          Path()
            ..moveTo(x - 9, y + 2)
            ..lineTo(x + 9, y + 2)
            ..lineTo(x + 6, y + 9)
            ..lineTo(x + 3, y + 3)
            ..lineTo(x, y + 9)
            ..lineTo(x - 3, y + 3)
            ..lineTo(x - 6, y + 9)
            ..close(),
          Paint()..color = _white);
      _circle(c, x - 5, y - 5, 3, _yellow);
      _circle(c, x + 5, y - 5, 3, _yellow);
      return;
    }
    _circle(c, x, y, 10, _yellow);
    _circle(c, x, y, 6, const Color(0xFFF2B705));
  }

  void _pillar(Canvas c, Ent e) {
    if (e.h <= 0) return;
    final x = e.x - w.camX, top = groundY - e.h;
    c.drawRRect(RRect.fromLTRBR(x, top, x + e.w, groundY + 4, const Radius.circular(8)), Paint()..color = const Color(0xFF9B6A45));
    c.drawRRect(RRect.fromLTRBR(x - 2, top, x + e.w + 2, top + 9, const Radius.circular(4)), Paint()..color = const Color(0xFF6CC24A));
    _circle(c, x + 13, top + 22, 5, _white);
    _circle(c, x + 27, top + 22, 5, _white);
    _circle(c, x + 12, top + 23, 2.5, _ink);
    _circle(c, x + 26, top + 23, 2.5, _ink);
  }

  void _bird(Canvas c, Ent e) {
    final x = e.x - w.camX, y = e.y, f = math.sin(w.t * 30) * 9;
    final body = Paint()..color = const Color(0xFF7B3FA0);
    c.drawOval(Rect.fromCenter(center: Offset(x, y), width: 34, height: 20), body);
    c.drawPath(Path()
      ..moveTo(x - 2, y - 4)
      ..lineTo(x + 12, y - 16 - f)
      ..lineTo(x + 14, y - 2)
      ..close(), body);
    c.drawPath(Path()
      ..moveTo(x - 16, y - 2)
      ..lineTo(x - 28, y + 1)
      ..lineTo(x - 16, y + 4)
      ..close(), Paint()..color = _yellow);
    _circle(c, x - 8, y - 3, 4, _white);
    _circle(c, x - 9, y - 3, 2, _ink);
  }

  void _player(Canvas c) {
    final p = w.p;
    final sq = p.squash * 0.25, sy = 1 - sq, sxs = 1 + sq;
    final dead = w.phase == Phase.dead;
    c.save();
    c.translate(playerX, p.y - 18 * sy);
    if (dead) c.rotate(p.rot);
    const foot = Color(0xFFC95F16);
    if (p.ground && (w.phase == Phase.play || w.phase == Phase.title)) {
      final a = math.sin(p.run * 2.2);
      _circle(c, -7 + a * 6, 16 * sy, 5, foot);
      _circle(c, 7 - a * 6, 16 * sy, 5, foot);
    } else if (!dead) {
      _circle(c, -8, 15, 5, foot);
      _circle(c, 8, 13, 5, foot);
    }
    c.scale(sxs, sy);
    _circle(c, 0, 0, 18, _orange);
    _circle(c, -6, -7, 6, const Color(0xFFFFB066));
    // 머리띠
    c.drawRect(const Rect.fromLTWH(-18, -11, 36, 6), Paint()..color = _red);
    final flap = math.sin(w.t * 18) * 3;
    c.drawPath(Path()
      ..moveTo(-16, -10)
      ..lineTo(-30, -14 + flap)
      ..lineTo(-28, -6 + flap)
      ..close(), Paint()..color = _red);
    if (dead) {
      final s = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = _ink;
      for (final ex in [2.0, 11.0]) {
        c.drawLine(Offset(ex - 3, -2), Offset(ex + 3, 4), s);
        c.drawLine(Offset(ex + 3, -2), Offset(ex - 3, 4), s);
      }
    } else {
      _circle(c, 3, 1, 5, _white);
      _circle(c, 12, 1, 4.5, _white);
      _circle(c, 5, 2, 2.4, _ink);
      _circle(c, 13.5, 2, 2.2, _ink);
    }
    c.restore();
  }
}
