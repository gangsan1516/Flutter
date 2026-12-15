import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kwadang_run/data/prefs_record_repository.dart';
import 'package:kwadang_run/domain/records.dart';
import 'package:kwadang_run/domain/run_world.dart';
import 'package:kwadang_run/main.dart';
import 'package:kwadang_run/presentation/intro_screen.dart';
import 'package:kwadang_run/presentation/kwadang_game.dart';

void main() {
  testWidgets('앱이 뜨고, 탭하면 메뉴가 사라지고 달린다', (tester) async {
    tester.view.physicalSize = const Size(2184, 1968); // 폴드7 펼친 화면 비율
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);

    final game = KwadangGame(repo: MemoryRecordRepository(), records: Records());
    await tester.pumpWidget(KwadangApp(game: game, showIntro: false));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(GameWidget<KwadangGame>), findsOneWidget);
    expect(find.text('기록 랭킹'), findsOneWidget);

    await tester.tapAt(const Offset(200, 200));
    await tester.pump(const Duration(milliseconds: 16));
    expect(game.world0.phase, Phase.play);
    expect(find.text('기록 랭킹'), findsNothing);

    // 몇 초 달려 본다(그리기 오류가 없는지).
    for (var i = 0; i < 180; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(game.world0.camX, greaterThan(0));
  });

  testWidgets('메뉴의 함정 도감 버튼이 도감을 연다', (tester) async {
    tester.view.physicalSize = const Size(2520, 1080); // 폴드7 바깥 화면(가로)
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    final game = KwadangGame(repo: MemoryRecordRepository(), records: Records());
    await tester.pumpWidget(KwadangApp(game: game, showIntro: false));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('함정 도감'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('함정 도감 0/8'), findsOneWidget);
    expect(game.world0.phase, Phase.title);
  });

  testWidgets('인트로가 끝나면 사라지고 게임 메뉴가 보인다', (tester) async {
    tester.view.physicalSize = const Size(2184, 1968);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    final game = KwadangGame(repo: MemoryRecordRepository(), records: Records());
    await tester.pumpWidget(KwadangApp(game: game));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(IntroScreen), findsOneWidget);

    // 인트로 중에 누르면 게임이 시작되지 않고 인트로만 건너뛴다.
    await tester.tapAt(const Offset(200, 200));
    await tester.pump(const Duration(milliseconds: 16));
    expect(game.world0.phase, Phase.title);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.byType(IntroScreen), findsNothing);
    expect(find.text('기록 랭킹'), findsOneWidget);

    await tester.tapAt(const Offset(200, 200));
    await tester.pump(const Duration(milliseconds: 16));
    expect(game.world0.phase, Phase.play);
    // 탭 인식기의 남은 타이머가 끝나도록 조금 더 달린다.
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  });

  testWidgets('인트로는 누르지 않아도 3초 안에 끝난다', (tester) async {
    tester.view.physicalSize = const Size(2520, 1080);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    final game = KwadangGame(repo: MemoryRecordRepository(), records: Records());
    await tester.pumpWidget(KwadangApp(game: game));
    await tester.pump(const Duration(milliseconds: 1600));
    expect(find.text('꽈당런'), findsWidgets); // 테두리 글자와 채운 글자
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.byType(IntroScreen), findsNothing);
  });
}
