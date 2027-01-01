# 강아지 얼굴 다시 입히기

뭉개진 얼굴 텍스처에 원본 정면 그림을 다시 입히고, 튀어나온 조각을 정리하고, 귀를 머리뼈에 붙입니다.

1. `PET_SRC` 에 굽기 전 GLB(`dog_<견종>.glb`, 커밋 3cb67e2 의 파일), `PET_REF` 에 정면 그림(`m3d_<견종>_front_1.png`, 저장소에 없음) 폴더를 지정
2. `out/` 폴더를 만들고 `python tools/asset3d/face/run.py shiba,corgi 미리보기` → `out/` 에 GLB 와 비교 그림
3. `python tools/asset3d/face/ears.py` → `assets/simulation/stage/` 에 저장
4. 웹 체험판은 `python tools/asset3d/build_site.py <demo/3d 경로>` 로 다시 만듦

- `finish.py`: 발바닥 구멍 메우기 + 발목 뼈(`leg_*_paw`) 추가, `bichon.py`: 비숑 머리 다시 만들기. `PET_IN`(고치기 전 GLB 폴더) `PET_OUT` `PET_REF` 를 지정하고 `python finish.py [견종…]`. 이미 고친 파일은 건너뜀
- `marks.py`: 견종별 눈·코·입 자리 / `bake.py`: 그림 맞추기·색 맞추기 / `write.py`: GLB 저장
- 이미 구운 GLB 를 다시 넣으면 두 번 구워지니 꼭 원래 파일을 쓰세요.

`tails.py`: 꼬리 바로잡기(등에 붙은 꼬리 끝 떼기, 꼬리뼈 다시 묶기). `finish.py` 다음에 한 번만 돌림.
