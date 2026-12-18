// 꼬마 산신 안드로이드 앱
// 게임은 assets/game/index.html (kkoma-sanshin/tools/release.py app 로 만든 출시판)을 기기 안에서 그대로 띄운다.
// 인터넷을 쓰지 않고, 기록은 웹뷰 저장소(localStorage)에만 남는다.
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

const gameAsset = 'assets/game/index.html';
const night = Color(0xFF141A3A);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const KkomaApp());
}

class KkomaApp extends StatelessWidget {
  const KkomaApp({super.key, this.gameBuilder});

  /// 시험에서 웹뷰 대신 다른 화면을 넣을 때 쓴다.
  final WidgetBuilder? gameBuilder;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '꼬마 산신',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: night, brightness: Brightness.dark)),
      home: GameScreen(gameBuilder: gameBuilder),
    );
  }
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, this.gameBuilder});
  final WidgetBuilder? gameBuilder;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  WebViewController? _web;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.gameBuilder == null) {
      _web = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(night)
        ..setNavigationDelegate(NavigationDelegate(
          // 게임 밖 주소로는 나가지 않는다 (앱 안 파일만 연다)
          onNavigationRequest: (r) => r.url.startsWith('file:') ? NavigationDecision.navigate : NavigationDecision.prevent,
        ))
        ..loadFlutterAsset(gameAsset);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 앱이 뒤로 가면 판을 멈춘다 (게임의 멈춤 단추를 누른 것과 같음)
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      _web?.runJavaScript("document.getElementById('pause')&&document.getElementById('pause').click()");
    }
    if (state == AppLifecycleState.resumed) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
  }

  Future<bool> _askQuit() async {
    _web?.runJavaScript("document.getElementById('pause')&&document.getElementById('pause').click()");
    final quit = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('꼬마 산신을 끌까요?'),
        content: const Text('하던 판은 이어지지 않아요.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('계속하기')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('끄기')),
        ],
      ),
    );
    return quit ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _askQuit()) SystemNavigator.pop();
      },
      child: Scaffold(
        backgroundColor: night,
        body: widget.gameBuilder?.call(context) ?? WebViewWidget(controller: _web!),
      ),
    );
  }
}
