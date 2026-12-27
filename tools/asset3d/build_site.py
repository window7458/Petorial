"""지우 화면(stage.html)에 버튼을 붙여 웹에서 바로 해 볼 수 있는 페이지를 만듦.  python build_site.py 나갈_폴더"""
import os, shutil, sys
here = os.path.dirname(os.path.abspath(__file__)); src = os.path.join(here, '../../assets/simulation/stage'); out = sys.argv[1]
os.makedirs(out, exist_ok=True)
for f in os.listdir(src):
    if f != 'stage.html': shutil.copy(os.path.join(src, f), out)
s = open(os.path.join(src, 'stage.html'), encoding='utf-8').read(); ui = open(os.path.join(here, 'site_ui.html'), encoding='utf-8').read().replace('/*COST*/', open(os.path.join(here, 'cost.js'), encoding='utf-8').read())
def put(a, b):
    global s; assert s.count(a) == 1, a; s = s.replace(a, b)
put('<title>Petorial Stage</title>', """<title>펫토리얼 3D 강아지</title>
<meta name="description" content="견종 20종 실사 3D 강아지와 놀고, 산책하고, 씻기고, 표정을 보는 펫토리얼 체험판">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Jua&display=swap">""")
put('<script type="module">\nimport * as THREE', ui + '\n<script type="module">\nimport * as THREE')
open(os.path.join(out, 'index.html'), 'w', encoding='utf-8').write(s)
