# 꽈당런 (kwadang-run)

탭 한 번으로 점프하는 함정 러너. 웹 시제품을 Flutter + Flame으로 옮긴 1주 차 판이다.

## 규칙 (시제품 v7과 같음)
- 자동으로 달리고, 탭(또는 스페이스)으로 점프, 공중에서 한 번 더 누르면 2단 점프.
- 함정 8종이 50m마다 하나씩 예고 없이 처음 나온다: 바삭 바닥 50m, 뜨는 상자 100m, 깜짝 가시 150m, 쿵 블록 200m, 미끼 동전 250m, 두더지 기둥 300m, 급습 새 350m, 정전 구간 400m.
- 상자는 밟고 올라갈 수 있다(상자 다리, 상자 계단). 옆에서 부딪히면 꽈당.
- 1000m마다 배경 5종이 바뀐다(햇살 들판 → 노을 사막 → 별밤 숲 → 눈꽃 산 → 용암 동굴). 엔딩 없음.
- 기록: 최고 점수, 함정 도감, 이 기기 랭킹 상위 10개(닉네임 8자).

## 구조
```
lib/
  domain/   규칙과 물리(순수 Dart). catalog.dart 함정·배경 목록, run_world.dart 한 판, records.dart 기록
  data/     기기 저장(shared_preferences)
  presentation/  Flame 게임(kwadang_game.dart), 캔버스 그림(world_painter.dart), 랭킹·도감 화면(overlays.dart)
test/       규칙 시험, 시험용 봇(bot.dart), 앱 시험
```

## 직접 돌리기
```
cd kwadang-run
flutter pub get
flutter test
flutter run
```

## 아직 없는 것
- 소리 (시제품은 브라우저 합성음. 소리 파일을 정하면 flame_audio로 붙인다)
- 구글 Play 게임즈 랭킹 (3주 차)

## 출처
- 글꼴: BM JUA (Jua), SIL Open Font License 1.1. `assets/fonts/OFL.txt`
- 게임 엔진: Flame (MIT), 저장: shared_preferences (BSD-3-Clause)
