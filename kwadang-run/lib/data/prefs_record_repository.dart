/// 기록을 기기 안(shared_preferences)에 저장한다.
library;

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/catalog.dart';
import '../domain/records.dart';

class PrefsRecordRepository implements RecordRepository {
  static const _kBest = 'kwadang-best', _kDex = 'kwadang-dex', _kRank = 'kwadang-rank', _kNick = 'kwadang-nick';

  @override
  Future<Records> load() async {
    final sp = await SharedPreferences.getInstance();
    final dex = <TrapKind>{};
    for (final n in sp.getStringList(_kDex) ?? const <String>[]) {
      final k = TrapKind.values.where((t) => t.name == n).firstOrNull;
      if (k != null) dex.add(k);
    }
    final ranks = <RankEntry>[];
    try {
      final raw = jsonDecode(sp.getString(_kRank) ?? '[]');
      if (raw is List) {
        for (final j in raw) {
          final r = RankEntry.fromJson(j);
          if (r != null) ranks.add(r);
        }
      }
    } on FormatException {
      // 깨진 값은 버린다.
    }
    final records = Records(best: sp.getInt(_kBest) ?? 0, dex: dex, ranks: ranks);
    records.setNick(sp.getString(_kNick) ?? Records.defaultNick);
    return records;
  }

  @override
  Future<void> save(Records r) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setInt(_kBest, r.best);
    await sp.setStringList(_kDex, [for (final k in r.dex) k.name]);
    await sp.setString(_kRank, jsonEncode([for (final e in r.ranks) e.toJson()]));
    await sp.setString(_kNick, r.nick);
  }
}

/// 시험용. 메모리에만 둔다.
class MemoryRecordRepository implements RecordRepository {
  Records _r = Records();

  @override
  Future<Records> load() async => _r;

  @override
  Future<void> save(Records records) async => _r = records;
}
