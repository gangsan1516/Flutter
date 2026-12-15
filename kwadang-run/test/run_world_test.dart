import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kwadang_run/domain/catalog.dart';
import 'package:kwadang_run/domain/records.dart';
import 'package:kwadang_run/domain/run_world.dart';

import 'bot.dart';

void main() {
  test('속도는 시제품과 같다: 0m 400, 1200m 뒤 최대 760', () {
    expect(RunWorld.speedAt(0), 400);
    expect(RunWorld.speedAt(600), 600);
    expect(RunWorld.speedAt(5000), closeTo(760, 1e-9));
  });

  test('시작 화면에서 누르면 바로 달리며 점프한다', () {
    final w = RunWorld(random: math.Random(1));
    expect(w.phase, Phase.title);
    w.press();
    expect(w.phase, Phase.play);
    expect(w.p.ground, isFalse);
  });

  test('함정은 정해진 거리 순서대로 처음 나온다', () {
    final w = RunWorld(random: math.Random(2));
    final order = <TrapKind>[];
    for (var x = 2000.0; x < 460 * pxPerMeter; x += 200) {
      w.generateUntil(x);
      for (final k in w.introduced) {
        if (!order.contains(k)) order.add(k);
      }
    }
    expect(order, TrapKind.values);
  });

  test('아무것도 안 누르면 결국 죽고, 죽은 원인이 기록된다', () {
    final w = RunWorld(random: math.Random(3));
    Cause? got;
    w.onDeath = (s, m, c) => got = c;
    w.press();
    for (var i = 0; i < 60 * 60 && w.phase == Phase.play; i++) {
      w.update(1 / 60);
    }
    expect(w.phase, Phase.dead);
    expect(got, isNotNull);
  });

  test('반응 0.25초 봇이 충분히 멀리 간다 (모든 구간을 지나갈 수 있다)', () {
    final r = runBot(seed: 7, runs: 6);
    // 시제품 v7 기준 같은 봇 중앙값 약 5,000m. Dart 판은 난수만 다르다.
    expect(r.meters.length, greaterThanOrEqualTo(3), reason: '봇이 40만 프레임 안에 몇 판을 끝냈는지');
    expect(r.median, greaterThan(1500), reason: '${r.deaths} ${r.meters}');
    // ignore: avoid_print
    print('bot 0.25s: median ${r.median.round()}m, max ${r.max.round()}m, deaths ${r.deaths}');
  });

  test('아무렇게나 눌러도 오류 없이 돈다', () {
    final r = runRandomPresser(seed: 11);
    expect(r.meters, isNotEmpty);
    // ignore: avoid_print
    print('random: ${r.meters.length} runs, max ${r.max.round()}m, deaths ${r.deaths}');
  });

  group('기록', () {
    test('랭킹은 점수순 상위 10개, 순위권 밖이면 0위', () {
      final rec = Records();
      final now = DateTime(2026, 12, 15);
      for (var i = 1; i <= 10; i++) {
        rec.record(score: i * 100, meters: i * 90, cause: const Cause.basic(BasicKind.pit), now: now);
      }
      expect(rec.ranks.length, 10);
      final low = rec.record(score: 50, meters: 40, cause: const Cause.basic(BasicKind.box), now: now);
      expect(low.rankPos, 0);
      final top = rec.record(score: 5000, meters: 4000, cause: const Cause.trap(TrapKind.bird), now: now);
      expect(top.rankPos, 1);
      expect(top.newBest, isTrue);
      expect(top.newDex, isTrue);
      expect(rec.ranks.first.date, '12/15');
      expect(rec.ranks.length, 10);
    });

    test('닉네임은 8자까지, 비면 꽈당이', () {
      final rec = Records()..setNick('   ');
      expect(rec.nick, '꽈당이');
      rec.setNick('가나다라마바사아자차');
      expect(rec.nick, '가나다라마바사아');
    });
  });
}
