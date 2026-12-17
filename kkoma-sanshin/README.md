# 꼬마 산신 (안드로이드)

꼬마 산신: 도깨비 밤의 안드로이드 앱. 게임 화면은 `assets/game/` 안의 출시판 HTML을 웹뷰로 띄운다.
인터넷 권한을 쓰지 않고, 기록은 기기 안 웹뷰 저장소에만 남는다.

- 패키지 이름: `com.sanjunior.kkoma_sanshin` (Play에 한 번 올리면 못 바꾼다)
- 게임 파일 바꾸기: 게임 소스 폴더에서 `python3 tools/release.py app <이 폴더>/assets/game` 로 다시 만들어 덮어쓴다.
- 버전: `pubspec.yaml`의 `version: 1.0.0+1`. Play에 올릴 때마다 `+` 뒤 숫자를 1씩 올린다.
- 빌드: `.github/workflows/kkoma-sanshin.yml`. Actions의 Artifacts에 APK(폰 설치)와 AAB(Play 업로드)가 나온다.
- 서명: 저장소 secret `KKOMA_UPLOAD_*` 4개가 있으면 업로드 키, 없으면 debug 키(폰 시험만 가능).
- 아이콘: `dart run flutter_launcher_icons` (assets/branding).
- 나중에 Flutter+Flame으로 다시 만들면 같은 패키지 이름으로 업데이트한다.

글꼴: Gowun Dodum, Gugi (SIL Open Font License 1.1, `assets/game/fonts/OFL.txt`). 외부 코드·그림 없음.
