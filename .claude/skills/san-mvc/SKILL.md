---
name: san-mvc
description: Flutter 프로젝트를 기능(Feature) 기준의 Model-Service-Controller(MVC) 폴더 구조로 초기화하거나, 지정한 폴더 아래에 새 기능의 MVC 모듈을 생성합니다.
argument-hint: "[기능명 | 경로/기능명 | 기능명 상위폴더]"
allowed-tools: Read, Write, Edit, Glob, Bash(mkdir *), Bash(flutter analyze)
---

# Flutter Feature-First MVC 생성기 (`/san-mvc`)

기능(Feature) 폴더 아래에 `models`, `services`, `controllers`, `views`를 둔다. 폴더 구조는 다른 전역 규칙보다 이 스킬의 Feature-First 규칙을 우선한다.

전달된 인자: `$ARGUMENTS`

## 1. 인자 파싱과 경로 결정

전달된 인자를 분석해 생성 대상 경로(`target_dir`)와 기능명(`snake_name`, `PascalName`)을 정한다.

| 인자 형태 | 예 | `target_dir` | `snake_name` | `PascalName` |
|---|---|---|---|---|
| 없음 | `/san-mvc` | `lib/home` | `home` | `Home` |
| 기능명만 | `/san-mvc chat` | `lib/chat` | `chat` | `Chat` |
| `/`가 포함된 경로 | `/san-mvc features/chat`, `/san-mvc lib/features/chat` | `lib/features/chat` | `chat` | `Chat` |
| 기능명과 상위 폴더 | `/san-mvc chat features`, `/san-mvc chat lib/features` | `lib/features/chat` | `chat` | `Chat` |

- 경로가 `lib/`로 시작하지 않으면 앞에 `lib/`를 붙인다.
- 경로로 받으면 마지막 폴더명을 기능명으로 쓴다.
- 인자가 공백으로 나뉘면 두 번째 인자를 상위 폴더로 쓴다.

파일을 만들기 전에 실제로 생성할 `target_dir` 전체 경로를 한 줄로 출력하고, 바로 작업을 진행한다.

## 2. 실행 절차

### 2.1 폴더 생성

`{{target_dir}}` 아래에 다음 4개 폴더를 만든다. `lib/` 바로 아래에 `models`, `views` 등을 직접 만들지 않는다.

- `{{target_dir}}/models`
- `{{target_dir}}/services`
- `{{target_dir}}/controllers`
- `{{target_dir}}/views`

### 2.2 템플릿으로 파일 생성

이 스킬의 `templates/`에 있는 4개 템플릿을 읽고 `{{snake_name}}`, `{{PascalName}}`을 치환해 생성한다.

| 템플릿 | 생성 파일 |
|---|---|
| `templates/model.dart.tmpl` | `{{target_dir}}/models/{{snake_name}}_model.dart` |
| `templates/service.dart.tmpl` | `{{target_dir}}/services/{{snake_name}}_service.dart` |
| `templates/controller.dart.tmpl` | `{{target_dir}}/controllers/{{snake_name}}_controller.dart` |
| `templates/page.dart.tmpl` | `{{target_dir}}/views/{{snake_name}}_page.dart` |

### 2.3 `lib/main.dart` 연결 (초기화할 때만)

- `flutter create`가 만든 기본 카운터 코드(`MyHomePage`, `_MyHomePageState`)가 남아 있을 때만 그 코드를 제거하고 아래처럼 연결한다.
  - `target_dir`에서 맨 앞의 `lib/`를 뺀 상대 경로(예: `home`, `features/home`)로 `import '<relative_dir>/views/{{snake_name}}_page.dart';`를 추가한다.
  - `MyApp`의 `home`을 `const {{PascalName}}Page()`로 바꾼다.
- 이미 사용자 정의 화면이 있는 프로젝트에 새 기능을 추가할 때는 `lib/main.dart`를 수정하지 않는다.

## 3. 아키텍처 규칙 (MUST)

- Service 파일에서는 `package:flutter/material.dart`, `package:flutter/widgets.dart`, `BuildContext`를 import하거나 참조하지 않는다.
- View 파일에서는 `setState()`를 쓰지 않고 `ListenableBuilder`로 상태를 처리한다.

## 4. 검증

`flutter analyze`를 실행해 import 오류와 린트 경고가 없는지 확인하고, 문제가 있으면 바로 고친다.
