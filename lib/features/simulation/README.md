# A영역: 입양 전 시뮬레이션 (게임)

가상 강아지를 키우며 입양 전에 실제 양육을 체험하는 화면들.

## 실행

```bash
flutter pub get
flutter run -d chrome        # 웹 (가장 빠르게 확인)
flutter run                  # Android / iOS
```

## 화면

| 화면 | 파일 | 내용 |
|---|---|---|
| 우리 집 (메인) | `screens/simulation_home_screen.dart` | 3D 강아지 + 게임 HUD, 돌봄 버튼, 산책 모드 |
| 상호작용 | 같은 파일 `_ActionDock` | 밥·간식·놀이·산책·씻기·재우기·치우기·병원, 탭해서 쓰다듬기 |
| 미니게임 | `_YardHud`, `_BathHud`, `_WalkHud` | 간식 던지기(바닥 탭), 마당 공 물어 오기 3번, 리드줄 산책(당기면 짧게 잡기), 욕조 목욕 4단계(문지르기), 방석에서 잠자기 |
| 집 꾸미기 | `screens/shop_screen.dart`, `data/shop_items.dart` | 가구·소품·벽지 구매(지출 기록), 배치/보관. ✨ 효과 있는 물건(숨숨집, 계단, 매트 등) |
| 상태 정보 | `screens/status_screen.dart` | 수치별 상태와 돌봄 팁 |
| 돌발 이벤트 | `widgets/event_card.dart`, `data/sim_events.dart` | 상황 → 선택지 → 결과와 배운 점 |
| 비용 리포트 | `screens/cost_report_screen.dart` | 지출 분류, 1년 예상 비용 |
| 입양 준비도 | `screens/readiness_screen.dart`, `models/readiness.dart` | 체험 기록으로 계산한 점수 |

## 구조

```
simulation/
├─ controller/sim_controller.dart   게임 로직 (시간 흐름, 행동, 이벤트, 비용)
├─ data/sim_events.dart             돌발 이벤트 목록 ← 이벤트 추가는 여기
├─ data/sim_storage.dart            저장 (shared_preferences)
├─ models/                          상태·지출·준비도 모델
├─ stage/                           3D 화면 다리 (웹: iframe, 모바일: WebView)
├─ screens/  widgets/  util/
assets/simulation/stage/stage.html  three.js 장면 + 미니게임 + 강아지(견종 20종)
```

- 시간은 **실제 시간** 기준으로 흐름. 메뉴 → 시간 배속에서 ×60, ×360 으로 빠르게 볼 수 있음.
- 메뉴 → "돌발 이벤트 바로 보기"로 이벤트를 바로 띄울 수 있음 (테스트·발표용).
- 강아지: `dog_<견종>.glb` 20종 (실사 모델 + 뼈대 + 동작). `glb.js` 로 읽고 `buildRealDog` 가 털 셸을 입힘. 크기·털 길이는 `REAL`, 동작 이름은 `ANIMS`(시간·콜백)와 GLB 클립을 `CLIP` 으로 연결. GLB 를 못 읽으면 `BREEDS` 값으로 만든 도형 강아지가 대신 나옴. 견종 특성(비용·활동량)은 `data/breeds.dart`.
- 표정: `petory.setMood('smile'|'happy'|'sad'|'angry'|'sulky'|'flustered'|'hungry'|'sleepy'|null, 약하게)`. 값은 `MOODS`, 견종별 눈·입 자리는 `FACE`. 앱에서는 `_syncStage` 가 상태 수치에 맞춰 부름. `petory.lookFace(true)` 는 얼굴 가까이 보기.
  턱·입꼬리·윗입술·눈썹·귀는 정점을 실제로 움직임(`FACE_GLSL`). 입 자리·길이(jl)·너비(jw)는 `FACE` 에서 견종별로 조절.
- 잠자기: 방석(`BED_POS`)에 올라가 몸을 말고 잠. 각도는 `CURL`. 카펫·방석 높이만큼 강아지를 올림(`rugTop`, `bedTop`).
- 화면을 가리는 창이 있으면 `petory.setInset(오른쪽px, 아래px)` 로 알려 주면 강아지와 손이 그 뒤로 숨지 않음.
- 야외: 원경 `tex_park.jpg`, 나무·관목은 `tex_leaf.png` 카드로 코드에서 만듦. 리드줄 쥔 손은 `prop_hand.glb` (`tools/asset3d/make_hand.py`).
- 웹 체험판: `python tools/asset3d/build_site.py 나갈폴더` → main 의 `demo/3d/` 에 넣으면 https://window7458.github.io/Petorial/3d/ 로 배포됨.
- 소품·바닥: `prop_*.glb` 는 `useProp` 이 도형 가구 자리에 끼워 넣음, 바닥·벽 사진은 `tex_*.jpg`. 새 GLB 는 `tools/asset3d/pack_app.py` 로 줄여서 이 폴더에 바로(하위 폴더 없이) 넣음 (모바일 서버가 파일 이름만 봄).
- 장면(집·마당·산책로·욕실)은 `stage.html` 안에서 three.js 도형으로 만듦. 집에서는 강아지가 스스로 돌아다님(`homeWander`).
- 건강 관련 이벤트(`medical: true`)는 결과 화면에 "진단 아님, 병원 방문" 안내가 자동으로 붙음. 수의사 감수 전 정보라 출처 확인 필요.

## B영역(공통)과 맞출 것

- `lib/app/app.dart` 는 지금 바로 시뮬레이션 화면을 띄움 → 스플래시·온보딩·모드 선택이 생기면 연결.
- `lib/core/theme/app_theme.dart` 색·글꼴은 임시값 → 공통 디자인 시스템으로 교체.
- `SimulationHomeScreen(controller: ...)` 로 컨트롤러를 바깥에서 넣을 수 있음 (하단 내비 등에서 공유할 때).
