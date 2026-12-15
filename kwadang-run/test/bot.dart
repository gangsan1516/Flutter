/// 시험용 봇. 웹 시제품 tools/cbot.js를 옮겼다.
/// 앞 지형을 보고 점프하며, 함정은 튀어나온 뒤 [reaction]초가 지나야 알아챈다.
library;

import 'dart:math' as math;

import 'package:kwadang_run/domain/catalog.dart';
import 'package:kwadang_run/domain/run_world.dart';

class BotResult {
  BotResult(this.deaths, this.meters);
  final Map<String, int> deaths;
  final List<double> meters;
  double get median => (meters.toList()..sort())[meters.length >> 1];
  double get max => meters.reduce(math.max);
}

class _Hz {
  _Hz(this.d, this.len);
  final double d, len;
}

BotResult runBot({required int seed, required int runs, double reaction = 0.25, int maxFrames = 400000}) {
  final w = RunWorld(random: math.Random(seed));
  final seen = <Ent, double>{};
  bool ok(Ent e) {
    if (reaction == 0) return true;
    seen.putIfAbsent(e, () => w.t);
    return w.t - seen[e]! >= reaction;
  }

  var near = <Ent>[];
  double surf(double x) {
    var top = double.infinity;
    for (final e in near) {
      if (e.kind == EntKind.ground && e.solid && x >= e.x && x <= e.x + e.w) top = math.min(top, groundY + e.dy);
      if (e.kind == EntKind.crate && x >= e.x && x <= e.x + e.w) top = math.min(top, groundY - e.h);
      if (e.kind == EntKind.floatCrate && !e.up && x >= e.x && x <= e.x + e.w) top = math.min(top, groundY - 34);
    }
    return top;
  }

  double rise(double h) {
    if (h <= 0) return 0;
    final d = jump1 * jump1 - 4 * 1300 * h;
    return d < 0 ? 1 : (jump1 - math.sqrt(d)) / 2600;
  }

  final deaths = <String, int>{};
  final meters = <double>[];
  const dt = 0.0167;
  var done = 0;
  for (var i = 0; i < maxFrames && done < runs; i++) {
    w.update(dt);
    if (w.phase == Phase.title) w.press();
    if (w.phase == Phase.play) {
      final p = w.p, v = w.speed, wx = w.camX + playerX, view = w.dark > 0 ? 150.0 : 630.0, cur = p.y;
      near = [
        for (final e in w.ents)
          if ((e.kind == EntKind.ground || e.kind == EntKind.crate || e.kind == EntKind.floatCrate) &&
              e.x <= wx + view + 400 &&
              e.x + e.w >= wx)
            e
      ];
      _Hz? wall, pit, hz;
      for (double d = 12; d < view; d += 4) {
        final s = surf(wx + d);
        if (s == double.infinity) {
          var e2 = d;
          while (e2 < d + 400 && surf(wx + e2) == double.infinity) {
            e2 += 4;
          }
          pit = _Hz(d, e2 - d);
        } else if (s < cur - 6) {
          wall = _Hz(d, cur - s);
        }
        if (wall != null || pit != null) break;
      }
      for (final e in w.ents) {
        double? s;
        var l = 0.0;
        if (e.kind == EntKind.drop && e.state >= 2 && e.y > 0) {
          s = e.x;
          l = e.w;
        }
        if (e.kind == EntKind.spikes && e.up) {
          s = e.x;
          l = e.w;
        }
        if (e.kind == EntKind.pillar && e.state == 2) {
          s = e.x;
          l = e.w;
        }
        if (e.kind == EntKind.bird && e.x - w.camX < 800 && (e.y - (p.y - 18)).abs() < 30) {
          s = wx + (e.x - wx) * v / (v + 560);
          l = 10;
        }
        if (s == null || !ok(e)) continue;
        if (s > wx - 5 && (hz == null || s - wx < hz.d)) hz = _Hz(s - wx, l);
      }
      final under = w.ents.where((e) => e.kind == EntKind.ground && e.crumble && e.state == 1).firstOrNull;
      final fl = w.ents
          .where((e) => e.kind == EntKind.floatCrate && e.up && e.x + 34 > wx - 14 && e.x - wx < v * 0.62 + 30)
          .firstOrNull;
      if (p.ground) {
        if (fl != null) {
          // 뜨는 상자: 가만히 지나간다
        } else if (under != null && under.t >= math.max(reaction, 0.02)) {
          w.press();
        } else if (wall != null && wall.d < v * rise(wall.len + 4) + 14) {
          w.press();
        } else if (pit != null && pit.d < math.max(20, (v * 0.66 - pit.len - 24) / 2) + 8) {
          w.press();
        } else if (hz != null && hz.d > 0 && hz.d < math.max(20, (v * 0.66 - hz.len - 24) / 2) + 8) {
          w.press();
        }
      } else if (fl == null && p.jumps < 2 && p.vy > -60) {
        if (wall != null && wall.d < 60) {
          w.press();
        } else if (pit != null && pit.len > 80 && pit.d < 20) {
          w.press();
        } else if (hz != null && hz.d > 0 && hz.d < 90) {
          w.press();
        } else if (p.jumps == 0 && p.vy > 200) {
          w.press();
        }
      }
    }
    if (w.phase == Phase.dead && w.deadT > 0.5) {
      final c = w.cause.toString();
      deaths[c] = (deaths[c] ?? 0) + 1;
      meters.add(w.camX / pxPerMeter);
      done++;
      seen.clear();
      w.press();
    }
  }
  return BotResult(deaths, meters);
}

/// 아무렇게나 누르는 봇. 오류 없이 돌아가는지만 본다.
BotResult runRandomPresser({required int seed, int frames = 60000}) {
  final w = RunWorld(random: math.Random(seed));
  final r = math.Random(seed + 1);
  final deaths = <String, int>{};
  final meters = <double>[];
  for (var i = 0; i < frames; i++) {
    w.update(0.0167);
    if (r.nextDouble() < 0.03) w.press();
    if (w.phase == Phase.dead && w.deadT > 0.5) {
      final c = w.cause.toString();
      deaths[c] = (deaths[c] ?? 0) + 1;
      meters.add(w.camX / pxPerMeter);
      w.press();
    }
  }
  return BotResult(deaths, meters);
}

/// 모든 함정 이름이 도감 목록에 있는지 확인용.
List<String> allTrapNames() => [for (final k in TrapKind.values) k.name];
