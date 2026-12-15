/// 함정, 기본 장애물, 배경 테마 목록.
/// 웹 시제품(kwadang-run/prototype/index.html)의 TRAPS, BASIC, THEMES를 그대로 옮겼다.
library;

/// 함정 종류. 순서가 곧 등장 순서다.
enum TrapKind { crumble, float, spikes, drop, mimic, pillar, bird, blackout }

/// 함정이 아닌 죽음 원인.
enum BasicKind { pit, box }

class TrapInfo {
  const TrapInfo({
    required this.name,
    required this.at,
    required this.tip,
    required this.lines,
  });

  /// 화면에 보이는 이름.
  final String name;

  /// 처음 나오는 거리(m).
  final int at;

  /// 도감에 보이는 요령.
  final String tip;

  /// 죽음 화면 대사 후보.
  final List<String> lines;
}

const Map<TrapKind, TrapInfo> traps = {
  TrapKind.crumble: TrapInfo(
    name: '바삭 바닥',
    at: 50,
    tip: '밟는 순간 흔들리면 바로 점프해요.',
    lines: ['바삭 바닥에 꽈당!', '멀쩡해 보였는데요', '밟자마자 과자처럼 부서졌어요'],
  ),
  TrapKind.float: TrapInfo(
    name: '뜨는 상자',
    at: 100,
    tip: '상자가 떠오르면 점프하지 말고 그냥 지나가요.',
    lines: ['뜨는 상자에 머리 쿵!', '이번 상자는 그냥 지나가는 거예요', '점프가 꼭 정답은 아니에요'],
  ),
  TrapKind.spikes: TrapInfo(
    name: '깜짝 가시',
    at: 150,
    tip: '가시가 솟으면 바로 점프해요.',
    lines: ['깜짝 가시에 콕!', '평평한 땅이 제일 무서워요', '어디서 나왔지?'],
  ),
  TrapKind.drop: TrapInfo(
    name: '쿵 블록',
    at: 200,
    tip: '하늘에서 떨어진 블록은 넘어요.',
    lines: ['쿵 블록에 납작!', '하늘에서 블록이 왔어요', '위도 좀 봐 주세요'],
  ),
  TrapKind.mimic: TrapInfo(
    name: '미끼 동전',
    at: 250,
    tip: '동전 줄은 일부러 안 먹는 것도 방법이에요.',
    lines: ['그 동전, 이빨 있었어요', '욕심은 꽈당을 불러요', '진짜랑 똑같았죠?'],
  ),
  TrapKind.pillar: TrapInfo(
    name: '두더지 기둥',
    at: 300,
    tip: '기둥이 솟는 순간 점프해요.',
    lines: ['두더지 기둥에 퍽!', '땅에서 기둥이 자라요', '두더지가 이겼어요'],
  ),
  TrapKind.bird: TrapInfo(
    name: '급습 새',
    at: 350,
    tip: '새가 보이면 바로 점프해요.',
    lines: ['급습 새에 정면충돌!', '새가 더 빨랐어요', '새가 갑자기 왜요'],
  ),
  TrapKind.blackout: TrapInfo(
    name: '정전 구간',
    at: 400,
    tip: '불이 꺼지기 전에 보이던 길을 기억해요.',
    lines: ['불 끄고 뛰면 위험해요', '어둠 속에서 꽈당', '정전은 예고가 없어요'],
  ),
};

class BasicInfo {
  const BasicInfo({required this.name, required this.lines});
  final String name;
  final List<String> lines;
}

const Map<BasicKind, BasicInfo> basics = {
  BasicKind.pit: BasicInfo(
    name: '구덩이',
    lines: ['구덩이에 꽈당!', '점프는 조금만 더 일찍', '발밑을 봐요, 발밑을'],
  ),
  BasicKind.box: BasicInfo(
    name: '상자',
    lines: ['상자에 이마를 쿵', '상자는 밟고 올라가요', '상자가 이겼어요'],
  ),
};

/// 죽음 원인. 함정 또는 기본 장애물 중 하나.
class Cause {
  const Cause.trap(TrapKind this.trap) : basic = null;
  const Cause.basic(BasicKind this.basic) : trap = null;

  final TrapKind? trap;
  final BasicKind? basic;

  String get name => trap != null ? traps[trap]!.name : basics[basic]!.name;
  List<String> get lines =>
      trap != null ? traps[trap]!.lines : basics[basic]!.lines;

  @override
  bool operator ==(Object other) =>
      other is Cause && other.trap == trap && other.basic == basic;

  @override
  int get hashCode => Object.hash(trap, basic);

  @override
  String toString() => trap?.name ?? basic!.name;
}

/// 1000m마다 바뀌는 배경. 색은 0xRRGGBB.
class Biome {
  const Biome({
    required this.name,
    required this.sky,
    required this.sun,
    this.sunY = 0,
    this.sunR = 0,
    required this.far,
    required this.near,
    required this.deep,
    required this.grass,
    required this.dirt,
    required this.dot,
    this.stars = false,
    this.snow = false,
    this.embers = false,
  });

  final String name;
  final (int, int) sky;
  final int? sun;
  final double sunY;
  final double sunR;
  final int far, near, deep, grass, dirt, dot;
  final bool stars, snow, embers;
}

const List<Biome> biomes = [
  Biome(name: '햇살 들판', sky: (0x2fb4c4, 0xc6f3e6), sun: 0xfff4c2, sunY: 86, sunR: 36, far: 0x93dcc8, near: 0x55b9a6, deep: 0x173338, grass: 0x6cc24a, dirt: 0x8a5a3b, dot: 0x7a4d31),
  Biome(name: '노을 사막', sky: (0xe8744a, 0xffd59a), sun: 0xfff0b3, sunY: 150, sunR: 48, far: 0xe3a56c, near: 0xc27840, deep: 0x3a2116, grass: 0xe9c46a, dirt: 0xb8793f, dot: 0x9c632f),
  Biome(name: '별밤 숲', sky: (0x141c44, 0x3a4a8c), sun: 0xf4f1d0, sunY: 76, sunR: 28, far: 0x2b3b6c, near: 0x1c4646, deep: 0x080b18, grass: 0x3fa36a, dirt: 0x4d3a52, dot: 0x3c2c42, stars: true),
  Biome(name: '눈꽃 산', sky: (0x8fcbea, 0xeef8fc), sun: 0xffffff, sunY: 90, sunR: 34, far: 0xd3e6f1, near: 0xa7c5d7, deep: 0x26303f, grass: 0xf4fbff, dirt: 0x7f8fa6, dot: 0x6b7a8f, snow: true),
  Biome(name: '용암 동굴', sky: (0x2a0b10, 0x9c2f1c), sun: null, far: 0x53191b, near: 0x361114, deep: 0xff5a1f, grass: 0xff8a2a, dirt: 0x4a2828, dot: 0x381c1c, embers: true),
];
