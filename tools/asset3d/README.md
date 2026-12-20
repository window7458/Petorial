# 3D 에셋 만들기: 그림 → 3D 모델 → 뼈대·동작

실사 그림(v3, 초록 배경)을 3D 모델로 바꾸고, 강아지에는 네발 뼈대와 동작을 넣어 three.js에서 바로 움직이게 한다.
**3D 변환·뼈대 단계는 돈이 안 든다.** (Kaggle 무료 GPU + Blender) 그림 생성만 구글 크레딧을 쓴다.

다른 Claude 세션에서 이어서 할 때는 이 문서의 "전체 실행"을 위에서부터 그대로 실행하면 된다.

## 결과 예시 (시바)

- 3D 변환: 같은 강아지의 **앞(3/4)·옆·뒤 그림 3장**을 한 번에 넣어서, 얼굴·귀·말린 꼬리·머리 뒤쪽까지 모양이 잡힘.
- 뼈대·동작: 서기, 걷기, 달리기, 앉기, 엎드리기, 자기, 밥 먹기, 킁킁, 꼬리 흔들기 등 15개.
- 그림 한 장만 넣으면 머리 뒤가 납작하고, 고개를 돌린 그림은 뼈대를 넣으면 얼굴이 무너진다. 그래서 아래 "그림 규칙"대로 그린다.
- 표정 변화는 아직 없음 (TRELLIS 메시에는 표정용 변형이 없음).

## 그림 규칙 (3D로 만들 강아지 그림)

뼈대를 넣기 쉬운 **중립 자세**로 그린다. 프롬프트는 `~/petdata_work/v3/pose3d.txt` + `dogstyle.txt`, 생성 스크립트는 `batch_3d.sh`.

- 네 다리로 곧게 서고, 네 발이 서로 떨어져 보이게
- 고개는 몸과 일직선으로 정면(몸이 향한 쪽)을 봄. **고개 기울이기·카메라 보기 금지**, 입 다물고 무표정
- 꼬리가 몸과 겹치지 않게, 그림자 없는 고른 조명
- 한 마리당 3장: `이름_front.png`(왼쪽 3/4 앞), `이름_side.png`(왼쪽 옆), `이름_back.png`(오른쪽 3/4 뒤). 옆·뒤는 앞 그림을 참조로 넣어 같은 개로 그림

## 준비 (한 번만)

| 도구 | 받는 곳 | 비고 |
|---|---|---|
| Blender 5.3 | https://download.blender.org/release/Blender5.3/ (windows-x64.zip, 공식 sha256 확인) | 압축만 풀면 됨. 예: `~/tools/blender/blender.exe` |
| Python 패키지 | `pip install gradio_client huggingface_hub pillow numpy scipy` | 가상환경 권장 |
| Hugging Face 로그인 (선택) | `huggingface-cli login` | 무료 GPU 사용량이 늘어남. 토큰은 절대 커밋하지 않기 |

**Mixamo는 못 쓴다.** Mixamo 자동 뼈대는 사람(두 발) 모양 전용이라 네발 강아지는 안 된다. 그래서 `rig_dog.py`가 메시 모양을 보고 뼈 위치를 직접 잡는다.

## 전체 실행

```bash
B=~/tools/blender/blender.exe           # Blender 경로
T=tools/asset3d
SRC=<v3 원본 폴더>                      # 예: m3d_shiba_front_1.png (초록 배경, 1024x1024)
W=work3d; mkdir -p $W/cut $W/glb $W/rigged

# 1) 초록 배경 지우기 → 투명 PNG
for k in shiba jindo corgi retriever maltese poodle shihtzu bichon mix; do
  for v in front side back; do python $T/cut_green.py $SRC/m3d_${k}_${v}_1.png $W/cut ${k}_$v; done
done

# 2) 3D 모델 만들기: 여러 개면 아래 Kaggle 노트북 (앞·옆·뒤를 묶어서 넣음)
#    몇 개만 급할 때: python $T/trellis_gen.py $W/glb $W/cut/shiba_front.png  (HF 무료, 그림 1장, 하루 4~5개)

# 3) 뼈대·동작 넣기 (Blender 백그라운드, 한 마리 약 10초)
for f in $W/glb/*.glb; do
  $B -b -P $T/rig_dog.py -- $f $W/rigged/$(basename $f)
done

# 4) 확인용 그림 (동작 8개를 옆에서 찍어 한 장으로)
$B -b -P $T/preview.py -- $W/rigged/shiba.glb $W/shiba_poses.png
```

- 앞뒤가 반대로 잡히면 3)에 `--flip`을 붙인다. 크기는 `--height 0.45`(미터, 기본값).
- 소품·가구는 1)~2)만 하면 된다 (뼈대 필요 없음). 소품 시트(한 장에 4개)는 `cut_green.py 시트.png 출력폴더 이름1,이름2,이름3,이름4`로 자른다.

## 3D 변환을 많이 할 때: Kaggle 또는 Colab (무료)

Hugging Face 무료 계정은 GPU를 하루 몇 분만 줘서 **하루 4~5개**가 한계다. 수십 개를 만들 때는 아래 노트북 `trellis_notebook.ipynb`를 Kaggle이나 Colab에서 돌린다. 같은 파일 하나로 둘 다 된다.

**2026-12-21 Kaggle T4에서 실제로 돌려 확인함**: 설치 약 25분, 한 개 45~60초. 강아지 20종(각 3장) + 소품 44개 전부 성공. 큰 물건(개집·수건·간식 병)은 GPU 메모리가 부족해서, 노트북이 seed·guidance를 바꿔 자동으로 다시 시도한다.

노트북은 Kaggle/Colab에 원래 깔린 파이썬·PyTorch를 쓰지 않는다. 그 버전이 너무 새로워서(Python 3.13, CUDA 13) TRELLIS 부품(spconv, kaolin 등)이 안 깔리기 때문. 대신 **잘 돌아가는 공식 데모 Space(`trellis-community/TRELLIS`)와 같은 환경(Python 3.10 + torch 2.8)을 `/tmp/venv`에 따로 만들고**, 데모와 같은 방법으로 nvdiffrast·diff-gaussian-rasterization을 빌드한다.

| | Kaggle (추천) | Colab |
|---|---|---|
| 무료 GPU | **T4** (P100은 CUDA 13에서 지원 안 돼서 쓰지 말 것), **일주일 30시간** | T4, 하루 몇 시간 (구글이 그때그때 정함) |
| 처음 할 일 | 가입 → 프로필 → Settings → **휴대폰 인증** (GPU·인터넷 쓰려면 필수) | 구글 로그인만 |
| 파일 올리기 | 데이터셋으로 올림 | 실행 중에 파일 선택 창이 뜸 |
| 결과 받기 | Output 탭에서 다운로드 | 자동으로 다운로드됨 |

### 1) 입력 zip 만들기 (내 컴퓨터)

```bash
# 투명 배경 PNG를 한 폴더에 모아 zip으로 (파일 이름이 그대로 GLB 이름이 됨)
cd work3d && zip -j petorial_3d_input.zip cut/*.png props_cut/*.png
```

### 2-A) Kaggle에서

1. https://www.kaggle.com 로그인 → 왼쪽 **Create → New Notebook**
2. 위 메뉴 **File → Import Notebook** → 이 저장소의 `tools/asset3d/trellis_notebook.ipynb` 선택
3. 오른쪽 패널 **Session options**: Accelerator = **GPU T4 x2**, **Internet = On**
4. 오른쪽 **Input → Upload → New Dataset** → `petorial_3d_input.zip` 끌어다 놓기 → 이름 `petorial-3d-input` → Create
5. 위 메뉴 **Run All**
   - 3번째 셀(설치)이 20~30분 걸림. 마지막에 `SETUP_DONE`이 나오면 성공
   - 4번째 셀에서 `OK 이름 (3 views) 50s [1/64]`처럼 한 줄씩 나옴
   - GPU 차례를 기다리느라 몇십 분 "Queued"일 수 있음 (무료라 정상)
6. 다 끝나면 오른쪽 **Output → glb_out.zip** 다운로드
7. 끝나면 오른쪽 위 **전원 버튼(Stop session)** 으로 꺼서 GPU 시간을 아끼기

### 2-A') Kaggle을 명령줄로 (Claude가 대신 돌릴 때)

Kaggle → Settings → API → **Create New Token** 으로 받은 토큰을 사용자가 직접 `~/.kaggle/access_token` 에 저장 (Claude는 토큰을 직접 넣지 않음, 저장소에 절대 커밋 금지). 그다음:

```bash
pip install kaggle six
# 데이터셋 (비공개): 폴더에 PNG + dataset-metadata.json {"title":"petorial-3d-full","id":"<아이디>/petorial-3d-full","licenses":[{"name":"other"}]}
kaggle datasets create -p kg_full              # 윈도우에선 상대 경로로 (절대 경로면 업로드 오류)
# 노트북: 폴더에 trellis_notebook.ipynb + kernel-metadata.json
#  {"id":"<아이디>/petorial-trellis","title":"petorial-trellis","code_file":"trellis_notebook.ipynb","language":"python","kernel_type":"notebook",
#   "is_private":true,"enable_gpu":true,"enable_internet":true,"machine_shape":"NvidiaTeslaT4","dataset_sources":["<아이디>/petorial-3d-full"]}
kaggle kernels push -p kg_k
kaggle kernels status <아이디>/petorial-trellis     # QUEUED → RUNNING → COMPLETE
kaggle kernels output <아이디>/petorial-trellis -p kg_out   # glb_out/*.glb + 로그 (윈도우: PYTHONUTF8=1)
```

### 2-B) Colab에서

1. https://colab.research.google.com → **파일 → 노트북 업로드** → `trellis_notebook.ipynb`
   (또는 GitHub 탭에서 `window7458/Petorial` 검색 → 이 파일)
2. **런타임 → 런타임 유형 변경 → T4 GPU** → 저장
3. **런타임 → 모두 실행** → 첫 셀 아래 **파일 선택**에서 `petorial_3d_input.zip`
4. 끝나면 `glb_out.zip`이 자동으로 다운로드됨
5. 끝나면 **런타임 → 런타임 연결 해제 및 삭제**

### 3) 받은 GLB에 뼈대 넣기 (내 컴퓨터)

```bash
unzip glb_out.zip -d work3d/          # work3d/glb_out/*.glb
for k in shiba jindo ...; do $B -b -P $T/rig_dog.py -- work3d/glb_out/$k.glb work3d/rigged/$k.glb; done
# 소품·가구는 뼈대 없이 glb_out 그대로 쓰면 됨
```

### 잘 안 될 때

| 증상 | 해결 |
|---|---|
| 첫 셀에서 `GPU가 안 붙었어요` | Colab: 런타임 연결 해제 및 삭제 → 유형 T4 → 다시 연결. 창에 "GPU 백엔드에 연결할 수 없음"이면 무료 한도 소진 → Kaggle로 |
| 설치 셀 실패 | 출력 마지막 40줄을 Claude에게 보여 주기 |
| `CUDA out of memory` (몇 개만) | 노트북이 seed 2~4·낮은 guidance로 자동 재시도함. 그래도 실패하면 그것만 모아 새 세션에서 다시 |
| 소품 밑에 검은 판이 붙어 나옴 | 그림이 너무 작을 때 생김 (예: 2x2 시트에서 자른 130px 똥). 512px로 키워 다시 넣고, `clean_floor.py in.glb out.glb 0.15`로 바닥판 제거 |
| Colab이 중간에 끊김 | 다시 **모두 실행**. 이미 만든 파일은 건너뛰지만, Colab은 세션이 끊기면 파일이 지워지니 중간중간 `glb_out` 폴더를 내려받기 |
| 앞뒤가 바뀐 강아지 | `rig_dog.py ... --flip` |

### 확인 영상 만들기

```bash
$B -b -P $T/render_video.py -- work3d/rigged/jindo.glb jindo.mp4    # 동작을 차례로 이어서 한 바퀴 도는 영상 (ffmpeg 필요)
```

GLB 파일은 Windows **3D 뷰어** 앱으로 열거나, 브라우저에서 https://gltf-viewer.donmccurdy.com 에 끌어다 놓으면 동작까지 재생해 볼 수 있다 (파일은 서버로 안 올라감).

## 만든 GLB 안에 있는 것

- 메시 1개 + 뼈대 `DogRig` (root, hips, chest, neck, head, tail1~2, 다리 4개 × 2마디)
- 동작(애니메이션 클립). 이름은 지우 브랜치 `assets/simulation/stage/stage.html`의 `ANIMS`와 같게 맞췄다.

| 클립 | 반복 | 쓰는 곳 |
|---|---|---|
| `Idle` `Walk` `Gallop` | 반복 | 기본, 걷기, 공 쫓기 |
| `Gallop_Jump` `Jump_ToIdle` | 한 번 | 점프, 착지 |
| `Sit` `Lie` `Sleep` | 반복 | 앉아, 엎드려, 자기 |
| `Eating` `Sniff` `Squat` | 반복 | 밥, 냄새 맡기, 배변 |
| `Wiggle` `Attack` `Idle_HitReact_Left/Right` | 반복/한 번 | 반가움, 장난, 쓰다듬기 반응 |

three.js에서 쓰는 법:

```js
const gltf = await new GLTFLoader().loadAsync('dogs/shiba.glb');
const mixer = new THREE.AnimationMixer(gltf.scene);
const clip = n => mixer.clipAction(THREE.AnimationClip.findByName(gltf.animations, n));
clip('Walk').play();                          // 매 프레임 mixer.update(dt)
```

## 지우 브랜치(A영역)에 필요한 에셋 목록

`stage.html`은 지금 강아지·가구·장면을 전부 three.js 도형으로 그린다. 아래를 GLB로 바꾸면 된다.

| 구분 | 항목 | 그림 | 상태 |
|---|---|---|---|
| 강아지 20종 | 시바, 진돗개, 코기, 골든리트리버, 말티즈, 푸들, 시츄, 비숑, 믹스, 포메라니안, 치와와, 래브라도, 요크셔테리어, 닥스훈트, 프렌치불도그, 비글, 슈나우저, 스피츠, 보더콜리, 사모예드 | v3 실사 `m3d_*_{front,side,back}` (로컬 `~/petdata_work/v3/out`) | **20종 3D + 뼈대 완료** (2026-12-21) |
| 집 가구 (상점) | 숨숨집, 강아지 계단, 미끄럼 방지 매트, 장난감 바구니, 노즈워크 매트, 패브릭 소파, 동그란 러그, 커튼, 스탠드 조명, 화분, 발바닥 액자, TV장, 사이드 테이블 | `v3furn1~3`, `v3plant` | 3D 완료 |
| 소품 | 밥그릇, 물그릇, 하네스·목줄, 테니스공, 간식 병, 뼈 장난감, 로프, 하트 쿠션, 방석, 배변봉투, 사료 봉투, 다육이, 개집, 책, 구급함, 달력 | `v3props1~4` (실사로 다시 그림) | 3D 완료 |
| 게임 소품 | 똥, 슬리퍼, 배변봉투 수거함, 재활용함, 화단, 욕조, 미용 테이블, 샴푸, 빗, 가위, 클리퍼, 수건 | `v3game1~3` | 3D 완료 |
| 장면 | 집(거실), 마당, 산책로, 욕실, 애견 미용실 | 거실·공원 배경 그림 있음 | 바닥·벽은 텍스처, 나머지는 가구 GLB로 조합 |
| 벽지·바닥 | 벽지 크림·민트·핑크·하늘, 원목 바닥, 욕실 타일, 미용실 바닥, 잔디, 산책로 | `v3tex_*` | 완료 (three.js 텍스처로 바로 사용) |

그림 생성은 실사 스타일(`~/petdata_work/v3/dogstyle.txt`, 소품은 `~/petdata_work/imagen/style_real.txt`, 초록 배경)로 Gemini 이미지 모델을 써서 만든다. **이 단계는 구글 크레딧을 쓰므로 팀 확인 후 진행.**
