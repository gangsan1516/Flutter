/// Flame 게임 본체. 입력을 받아 RunWorld를 돌리고 WorldPainter로 그린다.
library;

import 'dart:math' as math;

import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../domain/catalog.dart';
import '../domain/records.dart';
import '../domain/run_world.dart';
import 'world_painter.dart';

class KwadangGame extends FlameGame with TapCallbacks, KeyboardEvents {
  KwadangGame({required this.repo, required this.records, math.Random? random})
      : world0 = RunWorld(random: random) {
    painter = WorldPainter(world0, records);
    world0.onDeath = _onDeath;
  }

  static const menuOverlay = 'menu', rankOverlay = 'rank', dexOverlay = 'dex';

  final RecordRepository repo;
  final Records records;

  /// 한 판의 규칙(순수 Dart). Flame의 world와 이름이 겹치지 않게 world0.
  final RunWorld world0;
  late final WorldPainter painter;

  @override
  Color backgroundColor() => const Color(0xFF24142B);

  @override
  Future<void> onLoad() async {
    overlays.add(menuOverlay);
  }

  void _onDeath(int score, int meters, Cause cause) {
    painter.outcome = records.record(score: score, meters: meters, cause: cause, now: DateTime.now());
    repo.save(records);
    overlays.add(menuOverlay);
  }

  void press() {
    if (overlays.isActive(rankOverlay) || overlays.isActive(dexOverlay)) return;
    final wasPlaying = world0.phase == Phase.play;
    world0.press();
    if (!wasPlaying && world0.phase == Phase.play) {
      painter.outcome = null;
      overlays.remove(menuOverlay);
    }
  }

  @override
  void onTapDown(TapDownEvent event) => press();

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    if (event is KeyDownEvent &&
        (event.logicalKey == LogicalKeyboardKey.space ||
            event.logicalKey == LogicalKeyboardKey.arrowUp ||
            event.logicalKey == LogicalKeyboardKey.keyW)) {
      press();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  void update(double dt) {
    super.update(dt);
    // 시제품과 같이 한 프레임 최대 1/30초. 버벅여도 벽을 뚫지 않게.
    world0.update(math.min(1 / 30, dt));
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    painter.paint(canvas, Size(size.x, size.y));
  }
}
