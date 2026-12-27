# 펫토리얼 (Petorial)

반려견 입양 전 미리 키워 보기 + 입양 후 생활 가이드 앱

- [CONCEPT.md](CONCEPT.md): 아이디어, API · 도구 정리
- [SCHEDULE.md](SCHEDULE.md): 팀 일정, 할 일, 아이디어 노트

## 브랜치

| 브랜치 | 용도 |
|---|---|
| `main` | 합친 결과 |
| `juyoung` | 주영 작업 (B 공통 코어) |
| `jiwoo` | 지우 작업 (A 입양 전 시뮬레이션) |
| `seungwon` | 승원 작업 (C 입양 후 튜토리얼) |

각자 자기 브랜치에서 작업하고 main으로 PR을 올려요.

## 역할 분담 · 기능 정리

| 영역 | 담당 | 폴더 | 한 줄 요약 |
|---|---|---|---|
| **A** 입양 전 시뮬레이션 (게임) | 지우 | `lib/features/simulation/` | 가상 강아지를 키우며 실제 양육을 체험 |
| **B** 공통 코어 (앱 기반 · 전체 UI) | 주영 | `lib/app/`, `lib/core/`, `lib/features/common/` | 진입 흐름, 디자인 시스템, 사용자·반려견, 알림, 설정 |
| **C** 입양 후 튜토리얼 & 관리 | 승원 | `lib/features/tutorial/` | 반려생활 지식을 단계별로 배우고 관리 |

### A. 입양 전 시뮬레이션 — 지우

하단 탭: **우리 집 · 체험 · 준비 · 마이**(마이는 B)

| 기능 | 화면 | 내용 |
|---|---|---|
| 가상 강아지 육성 | 우리 집 | 밥 · 놀이 · 수면 · 청소 돌보기 |
| 상호작용 | 체험 | 밥 주기, 놀아 주기, 씻기, 재우기 |
| 상태 시스템 | 상태 정보 | 배고픔, 행복, 건강, 청결 수치와 게이지 |
| 돌발 이벤트 · 선택지 | 돌발 이벤트 | "신발을 물어뜯어요" 같은 상황과 선택 결과 |
| 실제 시간 돌봄 알림 | (알림) | 새벽 낑낑, 출근 전 배변 산책 → B의 `NotificationCenter`로 보내기 |
| 가상 지출 · 비용 시뮬레이션 | 비용 리포트 | 사료 · 병원 · 미용 · 갑작스러운 수술비 누적 |
| 견종 매칭 | 준비 | B의 사용자 정보(주거 형태, 외출 시간, 활동량)로 맞는 견종 추천 |
| 입양 준비도 평가 | 입양 준비도 | 체험 기록으로 준비도(%) 리포트 → "실전으로 넘어가기" |

### B. 공통 코어 — 주영

| 기능 | 화면 · 코드 | 내용 | 상태 |
|---|---|---|---|
| 앱 초기 진입 흐름 | 스플래시 → 온보딩(3장) | 앱 소개 · 기능 안내, 건너뛰기 | ✅ |
| 모드 선택 · 내비게이션 | 모드 선택, `MainShell` | 입양 전 / 입양 후 큰 카드 2개, 모드별 하단 탭 4개, 탭별 화면 상태 유지 | ✅ |
| 진입 단계 가드 | `app/router.dart` | 온보딩 → 모드 → 프로필 순서가 안 끝나면 그 단계로 보냄, 다른 모드 탭 접근 차단 | ✅ |
| 사용자 정보 | 프로필 설정 · 수정 | 닉네임, 주거 형태, 외출 시간, 활동량, 반려 경험, 기상 · 취침 시각, 함께 사는 사람 | ✅ |
| 반려견 등록 · 관리 | 반려견 등록 · 수정 · 목록 | 이름, 견종, 크기, 성별, 생일, 입양일, 몸무게, 중성화, 사진, 메모 / 대표 반려견 선택 / 나이 · 생애 주기(퍼피 · 성견 · 노령견) 계산 | ✅ |
| 실전으로 넘어가기 | 마이 | 가상 강아지 프로필을 실제 반려견으로 복사하고 입양 후 모드로 전환 | ✅ |
| 알림 시스템 | 알림 센터, `NotificationCenter` | 돌봄 · 미션 · 일정 · 안내 분류, 바로 알림 / 예약 알림, 읽음 · 모두 읽음 · 밀어서 삭제, 누르면 해당 화면 이동, iOS 로컬 알림 | ✅ |
| 설정 | 설정 | 알림 켜기 · 분류별 끄기 · 새벽 알림 허용, 프로필 · 반려견 · 모드 변경 | ✅ |
| 데이터 관리 | 설정 | 기기 저장(로컬), 내 데이터 JSON 내보내기, 전체 초기화 | ✅ |
| 디자인 시스템 | `app/theme/`, `core/widgets/` | 색 · 글자 · 간격 · 라운드 토큰, 공통 컴포넌트 14종 | ✅ (기본) |
| Firebase 연동 | `LocalStore` 교체 | 로그인, Firestore 저장, 공공데이터 프록시 | ⬜ |

#### 주영 — 12월 27일 업데이트

**바로 열기:** [앱 미리보기 (Flutter 앱 그대로)](https://window7458.github.io/Petorial/preview/) · [3D 강아지 체험](https://window7458.github.io/Petorial/3d/) · [견종 찾기 · 준비 · 양육비](https://window7458.github.io/Petorial/app/) · [상담 챗봇](https://window7458.github.io/Petorial/chat/)

![3D 강아지 체험](docs/img/3d.jpg)

| 완성 | 내용 |
|---|---|
| 3D 강아지 체험 | 실사 강아지 20종, 장면 5곳, 말썽 상황 10가지, 견종별 소리, 우리 집 사진 배경 |
| 앱 흐름 (웹) | 견종 퀴즈 → 3D 체험 → 준비 체크리스트 → 보호소 찾기, 양육비 누적 |
| 상담 챗봇 (웹) | 출처를 확인한 자료 94개로 답변 |
| 입양 후 화면 합치기 | 승원의 홈 · 로드맵 · 가이드 · 기록을 공통 앱에 연결 |

| 수정 | 내용 |
|---|---|
| 응급 팝업 | 급한 증상이면 병원 찾기 창이 뜨고, 현재 위치에서 가까운 병원을 안내 |
| 배고픔 · 산책 | 실제 시간에 맞춰 천천히 바뀜 |
| 강아지 얼굴 | 치와와 코 두 개 등, 20마리를 세 번 검토하고 수정 |

![앱 흐름, 양육비, 응급 팝업](docs/img/web.jpg)
![입양 후 화면](docs/img/app-post.jpg)

자세한 내용: [12월 27일 작업 정리](https://github.com/window7458/Petorial/blob/juyoung/docs/2026-12-27-주영-작업정리.md)

#### 한 앱으로 합치기

웹에서 따로 돌던 기능과 A · B · C 화면이 Flutter 앱 하나로 이어져요.

| 흐름 | 코드 | 내용 |
|---|---|---|
| 견종 찾기 | `features/match/` | 질문 5개 + 프로필 → 추천 3종 → 이름 짓기. 고른 견종은 끝까지 그대로 |
| 우리 집 (3D) | `features/simulation/` | 우리 집 사진으로 방 꾸미기. 배고프면 배고픈 표정처럼 상태에 따라 표정이 자동으로 바뀜. 앱을 나가 있으면 알림 예약 |
| 기록 | `simulation/screens/report_screen.dart` | 입양 준비도, 쓴 돈, 돌봄 기록 |
| 준비 | `features/prep/` | 체크리스트, 양육비, 접종 · 사회화, 위험 음식, 입양처 |
| 돌봄 상담 · 병원 | `features/care/` | 자료 94개로 답변, 급하면 병원 찾기 창 |
| 양육비 기록 (입양 후) | `features/cost/` | 한 끼 값, 달별 · 종류별 합계 |

![앱 입양 전 화면](docs/img/app-pre.jpg)

발표용 도구(돌발 이벤트 바로 보기, 용돈)는 평소에 숨겨져 있어요. 켜려면 `flutter run --dart-define=DEMO_TOOLS=true`.

### C. 입양 후 튜토리얼 & 관리 — 승원

하단 탭: **홈 · 로드맵 · 가이드 · 마이펫**(마이펫은 B)

| 기능 | 화면 | 내용 |
|---|---|---|
| 오늘의 미션 · 실천 체크 | 홈 | 오늘 할 미션, 실천 여부 체크 |
| 발자국 로드맵 | 로드맵 | 월드 · 스테이지 선택, 완료 · 진행 중 · 미완료 구분 |
| 학습 콘텐츠 | 학습 콘텐츠 | 한 화면에 한 개념 (설명 · 영상 · 퀴즈), 출처 표시 |
| 퀴즈 | 퀴즈 | 바디랭귀지, 응급 상황 대처 |
| 미션 완료 · 보상 | 완료 화면 | 가벼운 보상 연출 |
| 건강 일정 | 건강 일정 | 예방접종 · 구충 · 검진 D-day → B의 `NotificationCenter.schedule`로 예약 알림 |
| 성장 기록 | 성장 기록 | 몸무게 · 사진 · 메모 (B의 반려견 정보와 연결) |

> 건강 · 안전 정보는 게임 진행도와 상관없이 볼 수 있어야 하고, 실제 반려견 건강을 게임 점수로 판단하지 않아요.

## 앱 실행 · 개발

```bash
flutter pub get
flutter run -d chrome      # 웹으로 빠르게 확인 (기기 알림은 웹에서 동작 안 함)
flutter test               # 테스트
flutter analyze
```

- Flutter 3.22 · Dart 3.4 기준. iOS 빌드는 Mac 또는 Codemagic에서 해요.
- 처음부터 다시 보려면 앱의 설정 → 데이터 초기화.
- 글꼴은 Pretendard로 지정만 해 두었어요. 폰트 파일(`assets/fonts`)을 넣기 전에는 기본 글꼴로 보여요.

### 폴더 구조

```
lib/
├── main.dart
├── app/                    # B: 앱 설정, 라우팅, 테마
│   ├── app.dart            #   Provider · 라우터 · 테마 묶기
│   ├── router.dart         #   경로, 진입 단계 가드, 모드별 탭 셸
│   └── theme/              #   디자인 토큰 (색, 글자, 간격, 라운드, 애니메이션)
├── core/                   # B: 공용 위젯, 상태 관리, 유틸
│   ├── data/local_store.dart        # 저장소 (지금 SharedPreferences, 나중에 Firestore)
│   ├── models/             #   AppMode, UserProfile, Dog, AppNotification, AppSettings
│   ├── navigation/tab_spec.dart     # 하단 탭 정의 형식
│   ├── services/device_notifier.dart # iOS 로컬 알림
│   ├── state/              #   AppState, NotificationCenter
│   ├── utils/              #   날짜 · 금액 형식, id
│   └── widgets/            #   공통 컴포넌트
└── features/
    ├── common/             # B: 스플래시, 온보딩, 모드 선택, 프로필, 반려견, 알림 센터, 설정, 마이
    ├── simulation/         # A: 입양 전 시뮬레이션
    ├── match/ · prep/      # 견종 찾기, 입양 준비 (입양 전)
    ├── care/ · cost/       # 돌봄 상담 · 병원, 양육비 기록
    └── tutorial/           # C: 입양 후 튜토리얼
```

### A · C가 B 코어를 쓰는 법

**1. 탭 화면 바꾸기** — A는 `features/simulation/simulation_tabs.dart`, C는 `features/tutorial/tutorial_tabs.dart`만 고쳐요. `FeaturePlaceholder`를 자기 화면으로 바꾸고, 하위 화면은 `routes`에 넣어요.

```dart
TabSpec(
  path: '/pre/home', label: '우리 집',
  icon: Icons.home_outlined, selectedIcon: Icons.home_rounded,
  builder: (_) => const SimHomeScreen(),
  routes: [GoRoute(path: 'event/:id', builder: (_, s) => EventScreen(id: s.pathParameters['id']!))],
),
```

**2. 공통 상태 읽기**

```dart
final app = context.watch<AppState>();
app.profile;     // 사용자 정보 (견종 매칭에 사용)
app.activeDog;   // 지금 보는 반려견 (입양 전이면 가상 강아지)
app.mode;        // AppMode.preAdoption / postAdoption
```

**3. 알림 보내기**

```dart
final n = context.read<NotificationCenter>();
await n.notify(category: NotificationCategory.care, title: '밥 먹을 시간이에요', route: '/pre/home');
await n.schedule(category: NotificationCategory.schedule, title: '예방접종 D-1',
    at: DateTime(2026, 12, 14, 10), route: '/post/guide');
```

**4. 내 데이터 저장** — 같은 `LocalStore`를 쓰고 키는 `sim.` / `tutorial.`로 시작해요. 그래야 설정의 내보내기 · 초기화에 같이 잡혀요.

```dart
final store = context.read<AppState>().store;
await store.setJson('sim.state', {...});
final saved = store.getJson('sim.state');
```

자기 상태 클래스(ChangeNotifier)를 만들면 `app/app.dart`의 `providers` 목록에 한 줄 추가해요.

**5. 공통 컴포넌트** — `import 'package:petorial/core/widgets/widgets.dart';`

| 컴포넌트 | 용도 |
|---|---|
| `PetorialScaffold`, `PetorialAppBar` | 화면 틀, 앱바 (`showBell: true`면 알림 종) |
| `PetorialPrimaryButton`, `PetorialSecondaryButton`, `BottomActionBar` | 주요 · 보조 버튼, 하단 고정 버튼 |
| `PetorialCard`, `MenuTile` | 카드, 메뉴 한 줄 |
| `PetorialBottomNavigation` | 하단 탭 (셸이 자동으로 씀) |
| `PetorialTextField`, `OptionChips`, `FormFieldBlock` | 입력칸, 하나 고르기 칩, 폼 항목 |
| `PetorialProgressBar`, `StatTile` | 게이지 · 진행률, 숫자 칸 |
| `PetorialModal`, `PetorialDialog` | 아래 시트 · 선택지, 확인 대화상자 |
| `PetorialBadge`, `PetorialToast` | 작은 라벨, 잠깐 뜨는 안내 |
| `PetorialEmptyState`, `PetorialLoadingView`, `PetorialAsyncView` | 빈 · 오류 상태, 로딩, Future 화면 |
| `DogAvatar`, `NotificationBell`, `SectionHeader` | 반려견 사진, 알림 종, 섹션 제목 |

색 · 글자 · 간격은 `AppColors`, `AppTextStyles`, `AppSpacing`, `AppRadius`만 써요. 화면마다 새 색이나 숫자를 만들지 않아요.

## 앱 형태 · 스택 (확정)

- **Flutter + Firebase**로 만들고 **iOS(App Store)**에 배포해요. 빌드는 Codemagic으로 해요.
- `demo/`는 화면과 흐름을 확인하는 웹 프로토타입이에요. 주소 끝에 `?reset`을 붙이면 처음부터 시작해요.
- `demo/app/` [견종 찾기·실전 준비·입양처·양육비](https://window7458.github.io/Petorial/app/), `demo/3d/` [3D 체험](https://window7458.github.io/Petorial/3d/), `demo/chat/` [상담](https://window7458.github.io/Petorial/chat/). 양육비 기록과 병원 24시 확인은 쓰는 사람 브라우저에만 저장돼요.

## 정보 · 데이터 출처

> 영상과 블로그 글은 만든 사람에게 저작권이 있어요. 내용을 가져와 앱에 넣지 않고, **원본을 보여 주거나 링크로 연결**해요.

### 1. API로 받는 것 (자동으로 최신)

| 앱 기능 | 출처 | 비용 |
|---|---|---|
| 유기견 입양 연결 | 공공데이터포털 [구조동물 조회 서비스](https://www.data.go.kr/data/15098931/openapi.do) (농림축산검역본부) | 무료, 하루 1만 건, 자동 승인 |
| 분실동물 | 공공데이터포털 [분실동물 조회 서비스](https://www.data.go.kr/data/15141910/openapi.do) | 무료 |
| 산책 점수: 날씨 | 공공데이터포털 기상청 단기예보 조회서비스 | 무료 |
| 산책 점수: 미세먼지 | 공공데이터포털 에어코리아 대기오염정보 (한국환경공단) | 무료 |
| 반려견 동반 장소 | 공공데이터포털 [반려동물 동반여행 서비스](https://www.data.go.kr/data/15135102/openapi.do) (한국관광공사) | 무료 |
| 견종 기본 정보 (크기, 수명, 성격) | [TheDogAPI](https://docs.thedogapi.com/docs/intro) (영어, 번역 필요) | 무료 키 |

**공공데이터포털 쓰는 순서**: data.go.kr 회원가입 → 데이터 검색 → 활용신청 (대부분 바로 승인) → 마이페이지에서 인증키 복사 → 주소 뒤에 `serviceKey=인증키`를 붙여 호출

**인증키는 앱 안에 넣지 않아요.** 앱을 뜯으면 키가 보여요. Firebase Cloud Functions가 대신 호출하거나, 하루 한 번 받아 Firestore에 저장하고 앱은 Firestore만 읽어요. Cloud Functions는 종량제(Blaze) 요금제가 필요하지만, 무료 사용량 안에서는 비용이 거의 없어요.

### 2. 영상 (유튜브)

- 앱 안에서 그대로 재생(임베드)해요. Flutter 패키지는 `youtube_player_iframe`을 써요.
  - 예: "분리불안" 문제행동 카드 밑에 전문가 영상 2~3개
- **YouTube Data API**(무료)로 주제별 검색을 하고, 영상 제목, 채널, 링크를 Firestore에 저장해요.
- 아무 영상이나 뜨지 않게 **믿을 만한 채널 목록**(훈련사, 수의사 채널)을 팀이 먼저 정하고 그 안에서만 골라요.
- 남의 영상 자막은 공식 API로 받을 수 없어요. 팀이 보고 우리 말로 요약하고 영상 링크를 출처로 달아요.

### 3. 전문 블로그

- **네이버 검색 API (블로그)**로 주제별 글을 찾아요. 무료이고 하루 2만 5천 건까지 돼요. 제목, 링크, 짧은 미리보기만 줘요.
- 앱에는 "더 읽어 보기" **링크 카드**로만 보여 줘요. 본문을 긁어 오면(크롤링) 저작권과 네이버 약관에 걸려요.
- 동물병원, 수의사 블로그처럼 출처가 분명한 곳 위주로 골라요.

### 4. 직접 만드는 것 (API 없음)

- 건강, 사료, 응급 대처, 바디랭귀지, 예방접종 일정은 팀이 정리해서 Firestore에 넣어요.
- 출처 후보: 국가동물보호정보시스템(animal.go.kr) 양육 정보, WSAVA 예방접종 가이드라인, ASPCA 개에게 위험한 음식 목록
- 그대로 복사하지 않고 **우리 말로 요약 + 항목마다 출처 표시**, 가능하면 수의사 감수를 받아요.
- 처음에는 퀘스트에 필요한 30~50개부터 만들어요.

### 추천 흐름

1. 믿을 만한 채널·블로그 목록 정하기 (10~20곳)
2. 퀘스트·문제행동 주제마다 API로 후보 영상·글 모으기
3. 팀이 보고 쓸 것만 골라 Firestore에 "주제 → 영상·글 링크"로 저장
4. 가이드 본문은 팀이 요약해서 직접 쓰고 출처 달기
