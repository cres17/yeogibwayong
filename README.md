<p align="center">
  <img src="assets/images/pets/default_pet.png" alt="여기봐용에 기본으로 들어 있는 고양이" width="124">
</p>

<h1 align="center">여기봐용</h1>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-02569B?style=flat&amp;logoColor=white&amp;logo=flutter" alt="Flutter" height="20">
  <img src="https://img.shields.io/badge/Provider-355A85?style=flat&amp;logoColor=white" alt="Provider" height="20">
  <img src="https://img.shields.io/badge/SQLite-003B57?style=flat&amp;logoColor=white&amp;logo=sqlite" alt="SQLite" height="20">
  <br>
  <img src="https://img.shields.io/badge/Kotlin-7F52FF?style=flat&amp;logoColor=white&amp;logo=kotlin" alt="Kotlin" height="20">
  <img src="https://img.shields.io/badge/Android-3DDC84?style=flat&amp;logoColor=black&amp;logo=android" alt="Android" height="20">
  <img src="https://img.shields.io/badge/UsageStats%20API-3DDC84?style=flat&amp;logoColor=black" alt="UsageStats API" height="20">
  <br>
  <img src="https://img.shields.io/badge/flutter__background__service-2F6B4F?style=flat&amp;logoColor=white" alt="flutter_background_service" height="20">
  <img src="https://img.shields.io/badge/WorkManager-4D5868?style=flat&amp;logoColor=white" alt="WorkManager" height="20">
  <img src="https://img.shields.io/badge/flutter__overlay__window-8A6420?style=flat&amp;logoColor=white" alt="flutter_overlay_window" height="20">
</p>

정해 둔 시간보다 앱을 오래 쓰면 내 반려동물이 화면 위에 나타나는 Android 앱입니다. 앱을 막지 않고 5초쯤 머물다 스스로 사라집니다. 사용 통계와 집중 타이머도 함께 들어 있습니다.

2026년 5월부터 혼자 기획하고 만들고 있습니다.

[화면](#화면) · [아키텍처](#아키텍처) · [문제 해결](#문제-해결) · [실행](#실행) · [자세한 설명](docs/how-it-works.md)

## 화면

<p align="center">
  <img src="docs/readme/screens/popup.webp" width="100%" alt="왼쪽은 다른 앱을 쓰는 중에 인스타그램 34분째라며 나타난 강아지 사진 팝업, 오른쪽은 오늘 쓴 시간과 앱별 제한">
</p>

<p align="center">
  <img src="docs/readme/screens/limit.webp" width="49%" alt="앱마다 하루 시간을 정함. 인스타그램이 정한 30분을 넘겨 막대가 빨갛다">
  <img src="docs/readme/screens/week.webp" width="49%" alt="일주일을 한눈에. 7일 사용 시간 막대그래프">
</p>
<p align="center">
  <img src="docs/readme/screens/play.webp" width="49%" alt="쓰다듬고, 흔들고, 두드리기. 게이지를 100% 채운 펫 놀이터">
  <img src="docs/readme/screens/timer.webp" width="49%" alt="집중 타이머와 연속 기록. 오늘 40분, 2번, 연속 5일">
</p>
<p align="center">
  <img src="docs/readme/screens/pet.webp" width="49%" alt="팝업에는 내 반려동물 사진. 대표 사진을 고르고 바꾸는 화면">
  <img src="docs/readme/screens/interval.webp" width="49%" alt="얼마나 자주 찾아올지. 화면에 머무는 시간 5초와 다시 찾아오는 간격 10분">
</p>

첫 번째 그림은 팝업 뒤의 앱만 그린 것이고 팝업은 실제 모습입니다. 사용 시간과 앱 아이콘은 예시이고, 강아지 사진은 Wikimedia Commons의 공개 사진입니다([출처](docs/readme/PHOTOS.md)).

## 아키텍처

<p align="center">
  <img src="docs/readme/architecture.png" width="1120" alt="여기봐용 아키텍처. 앱 화면, 포그라운드 감시 서비스, 팝업이 서로 다른 실행 환경에서 돈다. 감시 서비스는 UsageStatsManager의 이벤트로 사용 시간을 계산하고 한도를 넘으면 팝업 엔진을 부른다. WorkManager가 15분마다 서비스를 확인한다. 기록은 SQLite에, 설정과 팝업 내용은 SharedPreferences에 둔다. 번호 1은 사용 시간 계산, 2는 엔진 경쟁, 3은 감시 이어 가기, 4는 타이머.">
</p>

앱 화면, 감시 서비스, 팝업은 서로 다른 Dart 실행 환경에서 돕니다. 변수를 나눠 쓸 수 없어서 기록은 SQLite, 설정은 SharedPreferences로 맞춥니다. 계정과 서버는 없고 사용 기록은 휴대폰 밖으로 나가지 않습니다.

<p align="center">
  <img src="docs/readme/flow.png" width="1120" alt="펫이 찾아오기까지. 감시 서비스가 5초마다 UsageStats 이벤트에서 전면에 있는 앱을 찾고, 화면 꺼짐과 잠금에서 구간을 닫으며 오늘 쓴 시간에 더한다. 한도를 넘으면 별도 Flutter 엔진이 오버레이를 그리고, 마지막 표시 시각을 popup_history에서 읽어 10분 뒤 다시 나타난다.">
</p>

| 위치 | 내용 |
|---|---|
| [`lib/services/`](lib/services) | 감시 서비스, 사용량 조회, 알림 |
| [`lib/overlay/`](lib/overlay) | 다른 앱 위에 뜨는 팝업의 별도 진입점 |
| [`lib/providers/`](lib/providers) | 타이머, 사용량, 반려동물 상태 |
| [`lib/data/`](lib/data) | SQLite 스키마와 저장소 |

## 문제 해결

<p align="center">
  <img src="docs/readme/story.png" width="1120" alt="01 왜 생긴 문제인가: 막지 않고도 사용 시간을 줄일 수 있을까. 02 풀어야 했던 문제: 앱이 꺼져 있어도 세고, 남의 화면 위에 떠야 함. 03 어떻게 풀었나: 사용 시간을 이벤트로 직접 계산, 팝업 엔진은 창이 떴을 때만 준비, 다시 켜져도 이어지는 감시, 남은 시간 대신 끝나는 시각을 저장. 04 고친 문제: 첫 실행에 앱이 켜지지 않음, 팝업이 뜨자마자 닫힘, 팝업이 두 번 뜸.">
</p>

### 1. 화면을 꺼 둔 시간까지 세면 안 됩니다

Android의 사용 기록에서 앱 전환 이벤트를 읽어 직접 이어 붙입니다. 다른 앱으로 넘어가거나, 화면이 꺼지거나, 잠기거나, 전원이 꺼지는 이벤트에서 구간을 닫습니다.

```dart
} else if ((event.type == 2 && event.package == active) ||
    event.type == 15 ||   // 화면 꺼짐
    event.type == 17 ||   // 잠금 화면
    event.type == 26) {   // 전원 꺼짐
  flush(event.time);
  active = null;
```

자정을 넘긴 사용은 하루가 시작하는 시각에서 잘라 오늘 몫만 더합니다. 이벤트는 하루 앞부터 읽어, 어제 켜 둔 앱도 놓치지 않습니다. 코드는 [`usage_events.dart`](lib/core/utils/usage_events.dart)에 있습니다.

### 2. 팝업이 앱보다 먼저 깨어나 있었습니다

처음 설치해 켤 때 앱이 뜨지 않거나, 팝업이 뜨자마자 닫히는 일이 있었습니다. 원인은 같았습니다. 오버레이 플러그인은 팝업을 띄울 때가 아니라 **앱을 켤 때** 팝업용 Flutter 엔진을 미리 실행합니다. 그 엔진이 앱과 동시에 DB를 만들려다 부딪혔고, 창도 없는데 닫기 타이머를 걸어 두었다가 나중에 뜬 팝업을 바로 닫았습니다.

창이 실제로 떠 있을 때만 준비하도록 바꿨습니다.

```dart
Future<void> _prepareIfShown({bool force = false}) async {
  if (!await FlutterOverlayWindow.isActive() || !mounted) return;
  // 여기부터 DB를 열고 닫기 타이머를 건다
```

코드는 [`overlay_main.dart`](lib/overlay/overlay_main.dart)에 있고, 같은 문제가 다시 생기지 않도록 테스트로 막아 두었습니다.

### 3. 감시 서비스는 언제든 꺼질 수 있습니다

휴대폰은 배터리를 아끼려고 백그라운드 서비스를 끕니다. WorkManager가 15분마다 확인해 다시 켭니다. 메모리에만 기억하면 다시 켜질 때마다 팝업이 바로 뜨기 때문에, 마지막으로 띄운 시각을 `popup_history` 테이블에서 읽어 간격(기본 10분)을 지킵니다.

검사 한 번이 5초를 넘기면 다음 검사와 겹쳐 팝업이 두 번 떴습니다. 앞 검사가 끝나지 않았으면 건너뜁니다.

```dart
if (state.checking) return;
state.checking = true;
try {
  await _checkUsage(service, db, state);
} finally {
  state.checking = false;
}
```

삼성과 샤오미는 제조사 절전 기능이 더 강해서 배터리 예외 설정까지 해 두는 편이 확실합니다. 앱에서 그 화면으로 바로 보내 줍니다.

### 4. 1초씩 빼는 타이머는 밀립니다

집중 타이머는 남은 시간을 줄여 가지 않고 끝나는 시각을 저장합니다. 화면은 매초 끝나는 시각에서 지금을 뺀 값만 보여 줍니다. 그래서 오차가 쌓이지 않고, 앱이 꺼졌다 켜져도 `active_timer`에서 읽어 그대로 이어집니다. 완료 기록과 상태 변경은 한 트랜잭션으로 묶었습니다.

## 실행

Flutter 3.44.6과 JDK 21, Android SDK 36으로 확인했습니다. Android에서만 동작합니다.

```bash
flutter pub get
flutter run
```

1. **제한** 탭에서 앱을 고르고 하루에 쓸 시간을 정합니다.
2. **설정 → 권한**에서 사용 기록 접근과 다른 앱 위에 표시를 허용합니다.
3. **놀이터**에 반려동물 사진을 올리고, 오른쪽 위 미리보기로 팝업을 확인합니다.
4. 홈에서 **쉬는 중**을 눌러 감시를 켭니다.

```bash
flutter analyze
flutter test
```

CI에서는 Android 35 에뮬레이터로 통합 테스트까지 돌립니다. 실제 휴대폰에서 더 확인할 일은 [검증 기록](docs/verification/2026-10-25.md)에, 권한과 저장 구조는 [자세한 설명](docs/how-it-works.md)에 있습니다.
