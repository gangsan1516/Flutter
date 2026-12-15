import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'data/prefs_record_repository.dart';
import 'presentation/intro_screen.dart';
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

class KwadangApp extends StatefulWidget {
  const KwadangApp({super.key, required this.game, this.showIntro = true});
  final KwadangGame game;

  /// 켤 때 인트로를 보여 줄지(시험에서는 끌 수 있다).
  final bool showIntro;

  @override
  State<KwadangApp> createState() => _KwadangAppState();
}

class _KwadangAppState extends State<KwadangApp> {
  late bool _intro = widget.showIntro;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '꽈당런',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: Brightness.dark, fontFamily: 'Jua'),
      home: Stack(
        children: [
          // 게임은 인트로 뒤에서 미리 떠 있다가, 인트로가 사라지면 그대로 보인다.
          GameWidget<KwadangGame>(
            game: widget.game,
            autofocus: true,
            overlayBuilderMap: {
              KwadangGame.menuOverlay: (_, g) => MenuOverlay(g),
              KwadangGame.rankOverlay: (_, g) => RankOverlay(g),
              KwadangGame.dexOverlay: (_, g) => DexOverlay(g),
            },
          ),
          if (_intro) Positioned.fill(child: IntroScreen(onDone: () => setState(() => _intro = false))),
        ],
      ),
    );
  }
}
