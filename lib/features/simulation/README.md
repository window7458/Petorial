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
  눈은 원본 사진 그대로 쓰고 눈꺼풀만 덮음. 화난 얼굴은 이빨 없이 눈썹·귀·콧등으로 표현. 얼굴 텍스처를 다시 만드는 법은 `tools/asset3d/face/README.md`.
- 잠자기: 방석(`BED_POS`)에 올라가 몸을 말고 잠. 각도는 `CURL`. 카펫·방석 높이만큼 강아지를 올림(`rugTop`, `bedTop`).
- 화면을 가리는 창이 있으면 `petory.setInset(오른쪽px, 아래px)` 로 알려 주면 강아지와 손이 그 뒤로 숨지 않음.
- 야외: 원경 `tex_park.jpg`, 나무·관목은 `tex_leaf.png` 카드로 코드에서 만듦. 리드줄 쥔 손은 `prop_hand.glb` (WebXR generic-hand, 손가락 뼈를 코드에서 접음), 산책길 사람은 `person_1~4.glb` (Microsoft Rocketbox). 둘 다 MIT 이고 문구는 `LICENSES.txt`. 하네스는 `buildHarness` 가 몸 둘레를 재서 만듦.
- 웹 체험판: `python tools/asset3d/build_site.py 나갈폴더` → main 의 `demo/3d/` 에 넣으면 https://window7458.github.io/Petorial/3d/ 로 배포됨. 주소 뒤에 `?breed=labrador&scene=walk` 처럼 견종(`dog_<견종>`)과 장면(home yard walk bath salon)을 붙여 열 수 있음, `&auto=0` 이면 조르기 끔. 체험판은 조르기가 켜져 있고, 조를 때 왼쪽 위에 작은 말풍선("배고파 보여요 — 밥 주기")이 떠서 누르면 그 돌봄을 함. 오른쪽 위(가로 화면은 왼쪽 아래) "소리" 버튼.
- 소품·바닥: `prop_*.glb` 는 `useProp` 이 도형 가구 자리에 끼워 넣음, 바닥·벽 사진은 `tex_*.jpg`. 새 GLB 는 `tools/asset3d/pack_app.py` 로 줄여서 이 폴더에 바로(하위 폴더 없이) 넣음 (모바일 서버가 파일 이름만 봄).
- 장면(집·마당·산책로·욕실)은 `stage.html` 안에서 three.js 도형으로 만듦. 집에서는 강아지가 스스로 지냄(`homeLife`): 돌아다니기·킁킁·앉기(`Sit`)·눕기(`Lie`)·뒷발로 긁기(`Scratch`)·기지개(`Stretch`)·몸 털기(`Shake`)·하품·보호자 쳐다보기·장난감 바구니/밥그릇 들르기. 앱이 `setBase` 로 다른 기본 동작(아픔 등)을 정하면 예전처럼 느긋하게 걷기만 함.
- 욕구와 조르기: `petory.setAuto(true, 빠르기)` 를 켜면 hunger·walk·play·sleep·potty 가 실제 시간으로 차오르고(0~1, 배고픔 약 9시간·산책 11시간·놀이/잠/배변 5시간, `HOURS`), 0.7 을 넘으면 강아지가 조름 — 배고프면 밥그릇(`BOWL_POS`) 앞에 앉아 보호자와 그릇을 번갈아 봄, 산책·놀이는 보호자 앞으로 와서 엎드려 기지개(놀자 자세)·깡충, 졸리면 하품하고 눕다가 더 졸리면 방석으로 가서 한 바퀴 돌고 잠(다 자면 스스로 일어남), 배변은 킁킁대며 맴돎. 기본은 꺼짐(앱의 상태 수치를 쓰려면 `setNeeds` 로 넣어 주면 됨).
  - 한 번에 하나만 조르고(약 45초), 안 들어주면 3~6분 쉬었다 다시 조름. 들어주면 8분은 조용함. `getNeeds()` 로 저장해 두고 `setNeeds()` 로 되살리면 창을 닫아도 이어짐. `passTime(시간)` 은 그만큼 건너뜀.
  - 부르는 것: `setAuto(on, speed)`, `setNeeds({hunger:0.8, ...})`, `satisfy(need, amount)`, `act('sit'|'lie'|'beg'|'scratch'|'stretch'|'shake'|'sniff'|'yawn'|'glance')`, `yawn()`, `setSound(on)`
  - 받는 이벤트: `need{need, level}` (0.7·0.92 를 넘을 때 한 번씩), `needMet{need}` (0.45 아래로 내려가면), `life{act, need?}` (지금 하는 몸짓: wander sniff sit lie scratch stretch shake glance toy bowl ask sleep wake)
  - 저절로 채워지는 것: 밥그릇 `showProp('bowl', true)` → hunger, 간식 → hunger·play 조금, 공 물어 오기·쓰다듬기 → play, 산책 → walk·potty, `pottyDone` → potty, 잠 → sleep.
  - 집에서 밥을 주면 늘 밥그릇 자리에 담기고, 강아지가 멀리 있으면 `play('Eating')` 때 걸어가서 먹음.
- 움직임: 몸이 보는 쪽으로만 걷고(크게 돌 땐 제자리에서 발을 떼며 돎), 속도는 서서히 붙고 도착 전에 줄어듦. 걷기·달리기 클립의 제 속도를 GLB 에서 재서(`measureGait`) 실제 속도에 맞춰 빠르기를 바꾸므로 발이 미끄러지지 않음. 같은 이동 안에서 속도에 따라 걷기 ↔ 달리기. 고개가 갈 쪽·공·간식·보호자를 먼저 봄(`gazeTarget`, `lookFx`), 꼬리는 기분에 따라 빠르기·폭·높이가 바뀜(`bodyFx`). 산책길 빠르기도 강아지 다리 길이에 맞춤.
- 까만 개(래브라도·믹스·보더 콜리 등): 눈 둘레 털색으로 까만 정도(`uDark`)를 재서 털 윤기, 비스듬한 면의 은은한 테두리 빛, 눈 아래 물기, 주둥이·눈썹 둘레 명암을 조금 더함(그린 무늬 없음).
- 테스트용: `petory.debugState()` (욕구·동작·걸음 빠르기 등 지금 상태), `petory.debugTurn(각도)`.
- 소리: `petory.setSound(true)` (기본 끔). 짖기·낑낑·으르렁·하울링·씹기·찢기·천둥은 `snd_*.mp3` (공개 녹음에서 배운 소리, `tools/asset3d/sound/`), 발소리·킁킁은 Web Audio.
  견종마다 `VOICE` 에서 짖는 종류(큰 개 bark, 작은 개 yap)·높낮이·크기·버릇(비글·사모예드 하울링, 프렌치 불도그·시츄 콧소리)을 정함. `petory.bark(횟수)`, `petory.voice('whine'|'growl'|'howl'|'bark')`.
- 말썽 상황: `petory.trouble('nip'|'slipper'|'tissue'|'sofa'|'accident'|'doorbell'|'zoomies'|'guard'|'alone'|'thunder')` → `{type:'trouble', kind}`.
  사용자가 고른 대처를 `petory.resolve('good'|'bad'|'ignore')` 로 알려 주면 강아지가 반응하고 `{type:'troubleEnd', kind, how}` 가 옴. 그냥 끝낼 때는 `petory.endTrouble()`.
  저절로 생기지는 않으니 앱에서 때를 정해 부르면 됨. 질문·선택지·설명·출처와 습관 계산은 `tools/asset3d/site_ui.html` 의 `T`, `habit` 참고 (설명은 `data/kb/chatbot` 자료, 수의사 감수 전).
- 공 물기: 던진 공은 턱 사이(`ballMouthPos`)에 물려 오고, 돌아와서 놓으면 굴러감. 공 크기는 견종 입 크기에 맞춤(`ballR`). 으르렁은 `uSnarl` 로 윗입술을 들고 윗니 메시(`rig.face.teeth`)를 보임.
- 배경 빛: 장면마다 주변 반사(`ENV` 실내·욕실/미용실·공원), 닿는 그림자(`under`, `corner`, `dogShade`), 나뭇잎 햇빛 얼룩(`dapple`), 흔들리는 잔디(`lawn`). 느린 폰에서는 `lawn` 의 포기 수를 줄이면 됨.
- 우리 집 사진 방: `petory.setRoom({src, rect:[왼,위,오른,아래], eye:[x,y]})` (0~1, 뒷벽 네모와 눈높이 점), `null` 이면 원래 방.
  사진 한 장을 바닥·벽·천장 상자에 되비추는 방식이라 가구는 입체가 아님. 진짜 입체로 하려면 아이폰 라이다 스캔(RoomPlan) 같은 게 필요함.
- 흰 개 털에 남은 검은 얼룩 지우기: `python tools/asset3d/face/clean_white.py bichon`.
- 건강 관련 이벤트(`medical: true`)는 결과 화면에 "진단 아님, 병원 방문" 안내가 자동으로 붙음. 수의사 감수 전 정보라 출처 확인 필요.

## B영역(공통)과 맞출 것

- `lib/app/app.dart` 는 지금 바로 시뮬레이션 화면을 띄움 → 스플래시·온보딩·모드 선택이 생기면 연결.
- `lib/core/theme/app_theme.dart` 색·글꼴은 임시값 → 공통 디자인 시스템으로 교체.
- `SimulationHomeScreen(controller: ...)` 로 컨트롤러를 바깥에서 넣을 수 있음 (하단 내비 등에서 공유할 때).

- 양육비(웹 체험판): 계산은 `tools/asset3d/cost.js`(`PetCost`). 밥·간식·미용·병원·날짜 보내기에 따라 견종별로 누적. 진료비는 2025년 농식품부 전국 평균, 사료 1kg 값과 미용비는 가정값. 앱(Flutter)에는 아직 없음.
