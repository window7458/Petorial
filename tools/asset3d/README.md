# 3D 에셋 만들기: 그림 → 3D 모델 → 뼈대·동작

v2 그림(초록 배경 실사풍 렌더)을 3D 모델로 바꾸고, 강아지에는 네발 뼈대와 동작을 넣어 three.js에서 바로 움직이게 한다.
**돈이 드는 단계는 없다.** (Hugging Face 무료 GPU + Blender)

다른 Claude 세션에서 이어서 할 때는 이 문서의 "전체 실행"을 위에서부터 그대로 실행하면 된다.

## 결과 예시 (시바)

- 3D 변환: 앞·옆·뒤 모양과 꼬리·귀·흰 배가 그림대로 나옴.
- 뼈대·동작: 서기, 걷기, 달리기, 앉기, 엎드리기, 자기, 밥 먹기, 킁킁, 꼬리 흔들기 등 15개.
- 한계: 그림 한 장으로 만들어서 **머리 뒤쪽이 납작**하다 (고개를 많이 숙이면 보임). 곱슬털(푸들·비숑)은 표면이 울퉁불퉁하다.
  → 개선하려면 같은 강아지의 옆·뒤 그림을 더 만들어 여러 장 입력(multiimages)으로 넣는다.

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
SRC=<v2 원본 폴더>                      # 예: v2stand_shiba_1.png (초록 배경, 1024x1024)
W=work3d; mkdir -p $W/cut $W/glb $W/rigged

# 1) 초록 배경 지우기 → 투명 PNG
for k in shiba jindo corgi retriever maltese poodle shihtzu bichon mix; do
  python $T/cut_green.py $SRC/v2stand_${k}_1.png $W/cut $k
done

# 2) 3D 모델 만들기 (무료, 한 마리 약 1분. 실패하면 같은 명령 다시 → 만든 건 건너뜀)
python $T/trellis_gen.py $W/glb $W/cut/*.png

# 3) 뼈대·동작 넣기 (Blender 백그라운드, 한 마리 약 10초)
for f in $W/glb/*.glb; do
  $B -b -P $T/rig_dog.py -- $f $W/rigged/$(basename $f)
done

# 4) 확인용 그림 (동작 8개를 옆에서 찍어 한 장으로)
$B -b -P $T/preview.py -- $W/rigged/shiba.glb $W/shiba_poses.png
```

- 앞뒤가 반대로 잡히면 3)에 `--flip`을 붙인다. 크기는 `--height 0.45`(미터, 기본값).
- 소품·가구는 1)~2)만 하면 된다 (뼈대 필요 없음). 소품 시트(한 장에 4개)는 `cut_green.py 시트.png 출력폴더 이름1,이름2,이름3,이름4`로 자른다.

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
| 강아지 9종 | maltese poodle shihtzu jindo bichon corgi shiba golden(retriever) mix | `v2stand_*` 있음 | 시바 완료, 나머지는 위 명령으로 |
| 집 가구 (상점) | 숨숨집, 강아지 계단, 미끄럼 방지 매트, 장난감 바구니, 노즈워크 매트, 패브릭 소파, 동그란 러그, 창문 커튼, 스탠드 조명, 아레카야자 화분, 발바닥 액자 | 없음 (새로 그려야 함) | 그림 생성 필요 |
| 소품 | 밥그릇, 물그릇, 하네스·목줄, 테니스공, 간식 병, 뼈 장난감, 로프, 하트 쿠션, 방석, 배변봉투, 사료 봉투, 화분, 개집, 책, 구급함, 달력 | `v2props1~4` 있음 | 바로 변환 가능 |
| 게임 소품 | 똥, 쉬, 슬리퍼, 배변봉투 수거함·재활용함·화단, 욕조, 미용 테이블, 빗·가위·클리퍼 | 없음 | 그림 생성 필요 |
| 장면 | 집(거실), 마당, 산책로, 욕실, 애견 미용실 | 거실·공원 배경 그림 있음 | 바닥·벽은 텍스처, 나머지는 가구 GLB로 조합 |
| 벽지 | 민트, 핑크, 하늘, 크림 | 없음 | 이음매 없는 텍스처 그림 |

"그림 생성 필요" 항목은 v2 그림과 같은 스타일(`~/petdata_work/imagen/style.txt`, 초록 배경)로 Gemini 이미지 모델을 써서 만든다. **이 단계는 구글 크레딧을 쓰므로 팀 확인 후 진행.**
