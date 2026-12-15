/// 기록: 최고 점수, 함정 도감, 이 기기 랭킹 상위 10개.
library;

import 'catalog.dart';

class RankEntry {
  const RankEntry({required this.name, required this.score, required this.meters, required this.date});

  final String name;
  final int score, meters;

  /// "12/15" 꼴.
  final String date;

  Map<String, Object> toJson() => {'name': name, 'score': score, 'm': meters, 'd': date};

  static RankEntry? fromJson(Object? j) {
    if (j is! Map) return null;
    final name = j['name'], score = j['score'], m = j['m'], d = j['d'];
    if (name is! String || score is! int || m is! int || d is! String) return null;
    return RankEntry(name: name, score: score, meters: m, date: d);
  }
}

/// 저장소 약속. 실제 저장은 data 층이 맡는다.
abstract interface class RecordRepository {
  Future<Records> load();
  Future<void> save(Records records);
}

/// 한 판이 끝났을 때 죽음 화면에 보여 줄 것.
class RunOutcome {
  const RunOutcome({required this.newBest, required this.newDex, required this.rankPos});
  final bool newBest, newDex;

  /// 1~10, 순위권 밖이면 0.
  final int rankPos;
}

class Records {
  Records({this.best = 0, Set<TrapKind>? dex, List<RankEntry>? ranks, this.nick = defaultNick})
      : dex = dex ?? {},
        ranks = ranks ?? [];

  static const defaultNick = '꽈당이';
  static const maxRanks = 10, maxNick = 8;

  int best;
  final Set<TrapKind> dex;
  List<RankEntry> ranks;
  String nick;

  /// 방금 끝난 판을 반영한다.
  RunOutcome record({required int score, required int meters, required Cause cause, required DateTime now}) {
    final newBest = score > best;
    if (newBest) best = score;
    var newDex = false;
    final trap = cause.trap;
    if (trap != null && !dex.contains(trap)) {
      dex.add(trap);
      newDex = true;
    }
    final entry = RankEntry(name: nick, score: score, meters: meters, date: '${now.month}/${now.day}');
    final list = [...ranks, entry]..sort((a, b) => b.score.compareTo(a.score)); // 같은 점수면 먼저 세운 기록이 위
    ranks = list.take(maxRanks).toList();
    final pos = ranks.indexOf(entry) + 1;
    return RunOutcome(newBest: newBest, newDex: newDex, rankPos: pos);
  }

  void setNick(String v) {
    final s = v.trim();
    nick = s.isEmpty ? defaultNick : (s.length > maxNick ? s.substring(0, maxNick) : s);
  }
}
