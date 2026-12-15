# 결정 기록 (결정 기록)

- 2026-12-15 APK는 GitHub Actions(ubuntu-latest)에서 만든다. 이유: 집 PC 없이도 push만 하면 폰에 깔 APK가 나오고, Android SDK를 따로 깔 필요가 없다.
- 2026-12-15 Flutter 버전은 3.50.3 stable로 고정한다. 이유: 저장소 `.metadata`가 만든 버전이 3.50.3이라 같은 버전이어야 빌드가 흔들리지 않는다.
- 2026-12-15 당분간 release APK도 debug 키로 서명한다. 이유: 폰 설치 시험만 할 때는 키 관리가 필요 없다. Play 출시 전에 업로드 키로 바꾼다.
- 2026-12-15 APK는 Actions의 Artifacts로만 올리고 GitHub Release는 만들지 않는다. 이유: 저장소가 공개라 Release는 누구나 받게 된다.
