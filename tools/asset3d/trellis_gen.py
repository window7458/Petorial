"""투명 배경 PNG -> 3D 모델(GLB). Hugging Face 무료 GPU 공간(TRELLIS)을 쓴다. 비용 없음.

    pip install gradio_client huggingface_hub
    python tools/asset3d/trellis_gen.py <출력 폴더> a.png b.png ...

- 기본 공간: trellis-community/TRELLIS (TRELLIS 1). 한 장에 약 40초~1분.
- microsoft/TRELLIS.2 는 품질이 더 좋지만 GPU 6분을 요청해서 무료 계정은 거절됨 (Hugging Face PRO 필요).
- Hugging Face에 로그인(`huggingface-cli login`)해 두면 무료 GPU 사용량이 늘어남. 토큰은 저장소에 넣지 말 것.
- 붐비면 실패할 수 있음 → 같은 명령을 다시 실행 (이미 만든 파일은 건너뜀).
"""
import sys, os, shutil, time
from gradio_client import Client, handle_file
from huggingface_hub import get_token

SPACE = os.environ.get('TRELLIS_SPACE', 'trellis-community/TRELLIS')
out, imgs = sys.argv[1], sys.argv[2:]
os.makedirs(out, exist_ok=True)
c = Client(SPACE, token=get_token(), verbose=False)
c.predict(api_name='/start_session')
for p in imgs:
    name = os.path.splitext(os.path.basename(p))[0]
    dst = os.path.join(out, name + '.glb')
    if os.path.exists(dst): print('skip', name); continue
    t = time.time()
    try:
        pre = c.predict(handle_file(p), api_name='/preprocess_image')
        # image, multiimages, seed, ss_guidance, ss_steps, slat_guidance, slat_steps, multiimage_algo, mesh_simplify, texture_size
        r = c.predict(handle_file(pre), [], 0, 7.5, 12, 3.0, 12, 'stochastic', 0.95, 1024, api_name='/generate_and_extract_glb')
        glb = r[2] if isinstance(r[2], str) else (r[2].get('value') or r[2].get('path'))
        shutil.copy(glb, dst)
        print('OK', name, round(time.time() - t), 's', flush=True)
    except Exception as e:
        print('FAIL', name, type(e).__name__, str(e)[:200], flush=True)
