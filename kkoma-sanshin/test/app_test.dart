import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kkoma_sanshin/main.dart';

void main() {
  testWidgets('앱이 뜨고 뒤로 가기에 끄기 확인 창이 나온다', (t) async {
    await t.pumpWidget(KkomaApp(gameBuilder: (_) => const Text('게임 자리')));
    expect(find.text('게임 자리'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('꼬마 산신을 끌까요?'), findsOneWidget);
    await t.tap(find.text('계속하기'));
    await t.pumpAndSettle();
    expect(find.text('게임 자리'), findsOneWidget);
  });

  test('게임 파일이 assets 목록에 있다', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final s = await rootBundle.loadString(gameAsset);
    expect(s, contains('꼬마 산신'));
    expect(s, isNot(contains('fonts.googleapis')));
  });
}
