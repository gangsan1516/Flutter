/// 꽈당런 한 판의 규칙과 물리. 그림과 저장은 모른다(순수 Dart).
/// 웹 시제품의 gen/update/jump/die를 그대로 옮겨서, 같은 지형과 같은 반응 시간이 나온다.
library;

import 'dart:math' as math;

import 'catalog.dart';

/// 화면 기준 크기(가상 좌표). 실제 화면에는 비율을 맞춰 늘려 그린다.
const double viewW = 800, viewH = 450;

/// 땅 높이, 캐릭터 x 위치, 중력, 1단·2단 점프 속도.
const double groundY = 360, playerX = 170, gravity = 2600, jump1 = 860, jump2 = 760;

/// 화면 1m = 40px.
const double pxPerMeter = 40;

enum Phase { title, play, dead }

enum EntKind { ground, coin, crate, floatCrate, spikes, drop, pillar, birdTrigger, bird, blackout }

/// 효과음 신호. 소리는 화면 쪽에서 낸다(1주 차는 소리 없음).
enum Sfx { jump, doubleJump, crumbleStep, crumbleBreak, floatUp, spikes, drop, dropLand, mimic, pillar, bird, blackout, coin, die, stage }

/// 길 위의 모든 것. 시제품처럼 한 클래스에 종류별 값을 모아 둔다.
class Ent {
  Ent(this.kind, {required this.x, this.w = 0, this.h = 0, this.y = 0});

  final EntKind kind;
  double x, w, h, y;

  // ground
  double dy = 0, vy = 0;
  bool solid = true, crumble = false;

  // 상태 값(바삭 바닥, 쿵 블록, 기둥, 새): 0 대기, 1 준비, 2 발동, 3 끝
  int state = 0;
  double t = 0;

  // 뜨는 상자, 가시
  bool up = false;
  double lift = 0;

  // 동전
  bool mimic = false, bad = false, taken = false;
  double r = 10, ph = 0;

  // 정전
  bool fired = false;
}

class Particle {
  Particle(this.x, this.y, this.vx, this.vy, this.life, this.r, this.color) : max = life;
  double x, y, vx, vy, life;
  final double max, r;
  final int color;
}

/// 함정이 튀어나올 때 뜨는 빨간 느낌표.
class Pop {
  Pop(this.x, this.y);
  final double x, y;
  double life = 0.5;
}

class Player {
  double y = groundY, vy = 0, squash = 0, rot = 0, run = 0, lastGround = 0, buf = -9;
  bool ground = true;
  int jumps = 0;
}

class RunWorld {
  RunWorld({math.Random? random, this.onSfx, this.onDeath}) : rnd = random ?? math.Random() {
    reset();
  }

  final math.Random rnd;
  void Function(Sfx)? onSfx;

  /// 죽었을 때 한 번 불린다. 점수, 거리, 원인을 넘긴다.
  void Function(int score, int meters, Cause cause)? onDeath;

  Phase phase = Phase.title;

  /// 첫 화면에서 배경이 흘러간 거리(px). 게임에는 영향이 없다.
  double titleX = 0;
  static const titleSpeed = 330.0;

  /// 화면에 보이는 가로 폭(가상 좌표). 넓은 화면이면 800보다 크다. 급습 새가 화면 오른쪽 끝에서 나오게 쓴다.
  double viewWidth = viewW;
  double camX = 0, speed = 330, genX = 0, shake = 0, t = 0;
  int coins = 0;
  List<Ent> ents = [];
  List<Particle> parts = [];
  List<Pop> pops = [];
  final Set<TrapKind> introduced = {};
  late Player p;

  int biomeI = 0, biomePrev = 0;
  double biomeFade = 1, banner = 0;

  double deadT = 0, crumbleT = -9, darkStart = -9, dark = 0;
  Cause cause = const Cause.basic(BasicKind.pit);
  String line = '';

  int get meters => (camX / pxPerMeter).floor();
  int get score => meters + coins * 5;

  static double speedAt(double m) => 400 * (1 + math.min(0.9, m / 1200));

  T _pick<T>(List<T> a) => a[rnd.nextInt(a.length)];
  void _sfx(Sfx s) => onSfx?.call(s);

  // ---------- 지형 만들기 ----------

  void _addGround(double x, double w, {bool crumble = false}) {
    ents.add(Ent(EntKind.ground, x: x, w: w)..crumble = crumble);
  }

  void _addCoin(double x, double y, {bool mimic = false}) {
    ents.add(Ent(EntKind.coin, x: x, w: 20, y: y)
      ..mimic = mimic
      ..ph = rnd.nextDouble() * 6);
  }

  void _arcCoins(double x0, double span, double peak, int mimicAt) {
    for (var i = 0; i < 5; i++) {
      final f = i / 4;
      _addCoin(x0 + span * f, groundY - 18 - 4 * peak * f * (1 - f), mimic: i == mimicAt);
    }
  }

  void _crate(double x, int tiles, int rows) =>
      ents.add(Ent(EntKind.crate, x: x, w: 34.0 * tiles, h: 34.0 * rows));

  double _crateChunk(double x, double jd, double m) {
    void run(double w) {
      _addGround(x, w);
      x += w;
    }

    run(200);
    if (rnd.nextDouble() < 0.5) {
      // 상자 다리: 두 칸 올라가서 다리를 건너고 구덩이를 뛰어넘는다.
      _crate(x, 1, 1);
      _crate(x + 140, 9, 2);
      for (var i = 0; i < 5; i++) {
        _addCoin(x + 175 + i * 56, groundY - 68 - 22);
      }
      if (m > 120 && rnd.nextDouble() < 0.6) _crate(x + 140 + 34 * 5, 1, 3);
      run(140 + 306);
      x += jd * (0.4 + rnd.nextDouble() * 0.15);
      if (m > 150 && rnd.nextDouble() < 0.5) {
        _addGround(x, 150, crumble: true);
        x += 150;
      }
      run(300);
    } else {
      // 상자 계단: 1층, 2층, 3층
      _crate(x, 2, 1);
      _crate(x + 150, 2, 2);
      _crate(x + 300, 2, 3);
      _arcCoins(x + 330, 200, 70, m > 200 && rnd.nextDouble() < 0.4 ? 2 : -1);
      run(368 + 320);
    }
    return x;
  }

  double _basicChunk(double x, double jd, double m) {
    void run(double w) {
      _addGround(x, w);
      x += w;
    }

    if (m > 25 && rnd.nextDouble() < 0.3) return _crateChunk(x, jd, m);
    final r = rnd.nextDouble();
    if (r < 0.28) {
      run(260);
      final gw = jd * (0.3 + rnd.nextDouble() * 0.25);
      _arcCoins(x - 40, gw + 80, 90, -1);
      x += gw;
      run(260);
    } else if (r < 0.48) {
      run(300);
      if (introduced.contains(TrapKind.float) && rnd.nextDouble() < 0.45) {
        ents.add(Ent(EntKind.floatCrate, x: x + 40, w: 34));
      } else {
        _crate(x + 40, 1, 1);
      }
      run(340);
    } else if (r < 0.62 && m > 60) {
      run(260);
      final gap = jd * 1.2;
      _crate(x + 40, 1, 1);
      _crate(x + 40 + gap, 1, 1);
      run(gap + 380);
    } else if (r < 0.78 && m > 250) {
      run(300);
      final gw = jd * 0.95;
      for (var i = 0; i < 6; i++) {
        _addCoin(x - 20 + i * (gw + 40) / 5, groundY - 120 - math.sin(i / 5 * math.pi) * 90);
      }
      x += gw;
      run(320);
    } else {
      run(200);
      for (var i = 0; i < 6; i++) {
        _addCoin(x + i * 44, groundY - 20);
      }
      run(340);
    }
    return x;
  }

  double _trapChunk(TrapKind k, double x, double jd) {
    switch (k) {
      case TrapKind.crumble:
        _addGround(x, 150, crumble: true);
        return x + 150;
      case TrapKind.float:
        _addGround(x, 360);
        ents.add(Ent(EntKind.floatCrate, x: x + 180, w: 34));
        return x + 360;
      case TrapKind.spikes:
        _addGround(x, 320);
        ents.add(Ent(EntKind.spikes, x: x + 130, w: 60));
        return x + 320;
      case TrapKind.drop:
        _addGround(x, 380);
        ents.add(Ent(EntKind.drop, x: x + 230, w: 50, h: 50, y: -70));
        return x + 380;
      case TrapKind.mimic:
        _addGround(x, 440);
        _arcCoins(x + 110, 220, 82, 2);
        return x + 440;
      case TrapKind.pillar:
        _addGround(x, 340);
        ents.add(Ent(EntKind.pillar, x: x + 170, w: 40));
        return x + 340;
      case TrapKind.bird:
        _addGround(x, 640);
        ents.add(Ent(EntKind.birdTrigger, x: x + 40, w: 10));
        return x + 640;
      case TrapKind.blackout:
        _addGround(x, 380);
        ents.add(Ent(EntKind.blackout, x: x + 200, w: 30));
        final gw = jd * 0.45;
        final x2 = x + 380 + gw;
        _addGround(x2, 700);
        _crate(x2 + 170, 1, 1);
        return x2 + 700;
    }
  }

  void _gen() {
    final m = genX / pxPerMeter, jd = 0.66 * speedAt(m);
    final unlocked = TrapKind.values.where((k) => m >= traps[k]!.at).toList();
    final fresh = unlocked.where((k) => !introduced.contains(k)).firstOrNull;
    var x = genX;
    void run(double w) {
      _addGround(x, w);
      x += w;
    }

    if (fresh != null) {
      introduced.add(fresh);
      run(400);
      x = _trapChunk(fresh, x, jd);
      run(320);
    } else if (unlocked.isNotEmpty && rnd.nextDouble() < (m > 350 ? 0.8 : 0.65)) {
      run(220 + rnd.nextDouble() * 140);
      x = _trapChunk(_pick(unlocked), x, jd);
      if (m > 350 && rnd.nextDouble() < 0.65) {
        run(200);
        x = _trapChunk(_pick(unlocked.where((k) => k != TrapKind.blackout).toList()), x, jd);
      }
      run(260);
    } else {
      x = _basicChunk(x, jd, m);
    }
    genX = x;
  }

  /// x(px)까지 지형을 미리 만든다.
  void generateUntil(double x) {
    while (genX < x) {
      _gen();
    }
  }

  void reset() {
    camX = 0;
    speed = 330;
    ents = [];
    genX = 0;
    coins = 0;
    introduced.clear();
    shake = 0;
    parts = [];
    pops = [];
    crumbleT = -9;
    darkStart = -9;
    dark = 0;
    biomeI = 0;
    biomePrev = 0;
    biomeFade = 1;
    banner = 0;
    p = Player();
    _addGround(0, 900);
    genX = 900;
    generateUntil(camX + 1900);
  }

  // ---------- 효과 ----------

  void _dust(double x, double y, int n, [int c = 0xf1dcc0]) {
    for (var i = 0; i < n; i++) {
      parts.add(Particle(x + (rnd.nextDouble() - 0.5) * 20, y, -60 - rnd.nextDouble() * 120,
          -rnd.nextDouble() * 160, 0.5, 3 + rnd.nextDouble() * 3, c));
    }
  }

  void _burst(double x, double y) {
    const cols = [0xff8a2a, 0xffd23f, 0xffffff, 0xe2453c];
    for (var i = 0; i < 22; i++) {
      final a = rnd.nextDouble() * math.pi * 2, s = 120 + rnd.nextDouble() * 320;
      parts.add(Particle(x, y, math.cos(a) * s, math.sin(a) * s - 120, 0.8, 3 + rnd.nextDouble() * 4, _pick(cols)));
    }
  }

  void _alarm(double sx, double sy) {
    pops.add(Pop(sx, sy));
    shake = math.max(shake, 5);
  }

  // ---------- 조작 ----------

  void _jump() {
    if (p.ground || (p.jumps == 0 && t - p.lastGround < 0.09)) {
      p.vy = -jump1;
      p.ground = false;
      p.jumps = 1;
      _sfx(Sfx.jump);
      _dust(playerX, p.y, 4);
    } else if (p.jumps < 2) {
      p.vy = -jump2;
      p.jumps = 2;
      _sfx(Sfx.doubleJump);
      for (var i = 0; i < 8; i++) {
        final a = i / 8 * math.pi * 2;
        parts.add(Particle(playerX, p.y - 4, math.cos(a) * 140, math.sin(a) * 60, 0.35, 3, 0xffffff));
      }
    } else {
      p.buf = t; // 착지 직후 자동 점프(입력 버퍼)
    }
  }

  /// 화면을 누르거나 스페이스를 눌렀을 때.
  void press() {
    if (phase == Phase.title) {
      reset();
      phase = Phase.play;
      _jump();
      return;
    }
    if (phase == Phase.dead) {
      if (deadT > 0.45) {
        reset();
        phase = Phase.play;
      }
      return;
    }
    _jump();
  }

  void _die(Cause c) {
    if (phase != Phase.play) return;
    phase = Phase.dead;
    deadT = 0;
    cause = c;
    shake = 16;
    _burst(playerX, p.y - 18);
    _sfx(Sfx.die);
    p.vy = (c == const Cause.basic(BasicKind.pit) || c == const Cause.trap(TrapKind.crumble)) ? -300 : -700;
    line = _pick(c.lines);
    onDeath?.call(score, meters, c);
  }

  /// 바삭 바닥이 부서진 직후 구덩이에 빠졌거나, 정전 중에 죽으면 그 함정 탓으로 친다.
  Cause _blame(BasicKind base) {
    if (t - crumbleT < 1.2 && base == BasicKind.pit) return const Cause.trap(TrapKind.crumble);
    if (t - darkStart < 2.4) return const Cause.trap(TrapKind.blackout);
    return Cause.basic(base);
  }

  static bool _hit(double ax, double ay, double aw, double ah, double bx, double by, double bw, double bh) =>
      ax < bx + bw && ax + aw > bx && ay < by + bh && ay + ah > by;

  // ---------- 한 프레임 ----------

  void update(double dt) {
    t += dt;
    if (shake > 0) shake = math.max(0, shake - dt * 40);
    if (dark > 0) dark -= dt;
    for (final q in parts) {
      q.life -= dt;
      q.vy += 900 * dt;
      q.x += q.vx * dt;
      q.y += q.vy * dt;
    }
    parts.removeWhere((q) => q.life <= 0);
    if (p.squash > 0) p.squash = math.max(0, p.squash - dt * 5);

    if (phase == Phase.dead) {
      deadT += dt;
      p.vy += gravity * 0.5 * dt;
      p.y += p.vy * dt * 0.5;
      p.rot += dt * 9;
      return;
    }
    if (phase == Phase.title) {
      // 첫 화면: 주인공이 제자리에서 달리고 배경만 흘러간다. 탭하면 진짜 달리기 시작.
      titleX += dt * titleSpeed;
      p.run += dt * titleSpeed / 38;
      return;
    }
    if (phase != Phase.play) {
      p.run += dt * 6;
      return;
    }

    speed = speedAt(camX / pxPerMeter);
    final bi = (camX / pxPerMeter / 1000).floor() % biomes.length;
    if (bi != biomeI) {
      biomePrev = biomeI;
      biomeI = bi;
      biomeFade = 0;
      banner = 2.6;
      _sfx(Sfx.stage);
    }
    if (biomeFade < 1) biomeFade = math.min(1, biomeFade + dt / 1.5);
    if (banner > 0) banner -= dt;
    camX += speed * dt;
    final wx = camX + playerX;
    p.run += dt * speed / 38;

    final spawned = <Ent>[];
    for (final e in ents) {
      final dist = e.x - wx;
      switch (e.kind) {
        case EntKind.ground:
          if (!e.crumble) break;
          if (e.state == 1) {
            e.t += dt;
            if (e.t > 0.24) {
              e.state = 2;
              e.solid = false;
              _sfx(Sfx.crumbleBreak);
            }
          }
          if (e.state == 2) {
            e.vy += gravity * dt;
            e.dy += e.vy * dt;
          }
        case EntKind.floatCrate:
          if (!e.up && dist < speed * 0.6) {
            e.up = true;
            _sfx(Sfx.floatUp);
            _alarm(e.x - camX + 17, groundY - 120);
          }
          if (e.up) e.lift = math.min(54, e.lift + dt * 700);
        case EntKind.spikes:
          if (!e.up && dist < speed * 0.6) {
            e.up = true;
            _sfx(Sfx.spikes);
            _alarm(e.x - camX + 30, groundY - 50);
          }
          if (e.up) e.h = math.min(28, e.h + dt * 600);
        case EntKind.drop:
          if (e.state == 0 && dist < speed * 0.8) {
            e.state = 2;
            _sfx(Sfx.drop);
            _alarm(e.x - camX + 25, 40);
          }
          if (e.state == 2) {
            e.y += 2000 * dt;
            if (e.y + e.h >= groundY) {
              e.y = groundY - e.h;
              e.state = 3;
              shake = 8;
              _sfx(Sfx.dropLand);
              _dust(e.x - camX + 25, groundY, 10, 0xcfc6b8);
            }
          }
        case EntKind.coin:
          if (e.mimic && !e.bad && dist < speed * 0.5) {
            e.bad = true;
            _sfx(Sfx.mimic);
            _alarm(e.x - camX, e.y - 34);
          }
          if (e.bad) {
            e.r = math.min(22, e.r + dt * 80);
            e.x -= 140 * dt;
            e.y = math.min(groundY - 64, e.y + 90 * dt);
          }
        case EntKind.pillar:
          if (e.state == 0 && dist < speed * 0.5) {
            e.state = 2;
            _sfx(Sfx.pillar);
            _alarm(e.x - camX + 20, groundY - 90);
            _dust(e.x - camX + 20, groundY, 8, 0xc99a6b);
          }
          if (e.state == 2) e.h = math.min(66, e.h + dt * 900);
        case EntKind.birdTrigger:
          if (e.state == 0 && dist < 150) {
            e.state = 2;
            spawned.add(Ent(EntKind.bird, x: camX + math.max(viewW, viewWidth) + 30, y: groundY - 22, w: 34));
            _sfx(Sfx.bird);
          }
        case EntKind.bird:
          e.x -= 560 * dt;
        case EntKind.blackout:
          if (!e.fired && wx >= e.x) {
            e.fired = true;
            dark = 1.8;
            darkStart = t;
            _sfx(Sfx.blackout);
          }
        case EntKind.crate:
          break;
      }
    }
    ents.addAll(spawned);

    // 착지 판정
    final prevY = p.y;
    p.vy += gravity * dt;
    p.y += p.vy * dt;
    final wasGround = p.ground;
    p.ground = false;
    if (p.vy >= 0) {
      for (final e in ents) {
        final isCrate = e.kind == EntKind.crate;
        if (!isCrate && (e.kind != EntKind.ground || !e.solid)) continue;
        if (wx + 11 > e.x && wx - 11 < e.x + e.w) {
          final top = isCrate ? groundY - e.h : groundY + e.dy;
          if (prevY <= top + 4 && p.y >= top) {
            p.y = top;
            if (!wasGround && p.vy > 500) {
              p.squash = 1;
              _dust(playerX, p.y, 5);
            }
            p.vy = 0;
            p.ground = true;
            p.jumps = 0;
            p.lastGround = t;
            if (e.crumble && e.state == 0) {
              e.state = 1;
              e.t = 0;
              crumbleT = t;
              _sfx(Sfx.crumbleStep);
              _alarm(playerX + 10, groundY - 60);
            }
          }
        }
      }
    }
    if (p.ground && t - p.buf < 0.12) {
      p.buf = -9;
      _jump();
    }

    // 부딪힘 판정
    final bx = wx - 12, by = p.y - 32;
    const bw = 24.0, bh = 30.0;
    for (final e in ents) {
      switch (e.kind) {
        case EntKind.crate:
          if (_hit(bx, by, bw, bh, e.x + 2, groundY - e.h + 6, e.w - 4, e.h - 6)) return _die(_blame(BasicKind.box));
        case EntKind.floatCrate:
          if (_hit(bx, by, bw, bh, e.x + 2, groundY - 34 - e.lift + 2, 30, 30)) return _die(const Cause.trap(TrapKind.float));
        case EntKind.spikes:
          if (e.h > 8 && _hit(bx, by, bw, bh, e.x + 4, groundY - e.h, e.w - 8, e.h)) return _die(const Cause.trap(TrapKind.spikes));
        case EntKind.pillar:
          if (e.h > 6 && _hit(bx, by, bw, bh, e.x + 3, groundY - e.h, e.w - 6, e.h)) return _die(const Cause.trap(TrapKind.pillar));
        case EntKind.bird:
          if (_hit(bx, by, bw, bh, e.x - 15, e.y - 8, 30, 16)) return _die(const Cause.trap(TrapKind.bird));
        case EntKind.drop:
          if (_hit(bx, by, bw, bh, e.x + 3, e.y + 3, e.w - 6, e.h - 3)) return _die(const Cause.trap(TrapKind.drop));
        case EntKind.coin:
          if (e.taken) break;
          final dx = e.x - wx, dy = e.y - (p.y - 18);
          final d = math.sqrt(dx * dx + dy * dy);
          if (e.bad) {
            if (d < e.r + 12) return _die(const Cause.trap(TrapKind.mimic));
          } else if (d < 26) {
            e.taken = true;
            coins++;
            _sfx(Sfx.coin);
          }
        default:
          break;
      }
    }
    if (p.y > groundY + 44) return _die(_blame(BasicKind.pit));

    ents.removeWhere((e) => e.x + e.w <= camX - 300);
    for (final q in pops) {
      q.life -= dt;
    }
    pops.removeWhere((q) => q.life <= 0);
    generateUntil(camX + 1900);
  }
}
