import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'data/prefs_record_repository.dart';
import 'presentation/kwadang_game.dart';
import 'presentation/overlays.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 가로 화면 고정, 상태 표시줄 숨김.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  final repo = PrefsRecordRepository();
  final records = await repo.load();
  runApp(KwadangApp(game: KwadangGame(repo: repo, records: records)));
}

class KwadangApp extends StatelessWidget {
  const KwadangApp({super.key, required this.game});
  final KwadangGame game;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '꽈당런',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: Brightness.dark, fontFamily: 'Jua'),
      // 첫 화면은 게임의 제목 화면이다. 주인공이 계속 달리고, 탭하면 바로 시작한다.
      home: GameWidget<KwadangGame>(
        game: game,
        autofocus: true,
        overlayBuilderMap: {
          KwadangGame.menuOverlay: (_, g) => MenuOverlay(g),
          KwadangGame.rankOverlay: (_, g) => RankOverlay(g),
          KwadangGame.dexOverlay: (_, g) => DexOverlay(g),
        },
      ),
    );
  }
}
