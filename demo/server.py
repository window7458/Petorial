"""펫토리얼 데모 서버

정적 파일(index.html 등)을 보여 주고, 사진·레시피 분석 요청만 Gemini(Vertex AI)로 대신 보낸다.
API 키나 토큰은 브라우저로 가지 않는다. 로그인은 `gcloud auth login` 된 계정을 쓴다.

    python demo/server.py            # http://127.0.0.1:8765
    GCP_PROJECT=<프로젝트 ID> python demo/server.py

엔드포인트 (POST, JSON)
- /api/room   {image, pet}         -> 가구 목록 + 위치 + 안전 점검
- /api/item   {image, pet}         -> 사료·간식·영양제·장난감 점검
- /api/recipe {pet, likes, dislikes, texture} -> 수제 간식 레시피 (금지 재료는 서버가 한 번 더 거름)

Flutter 앱에서는 같은 프롬프트를 Firebase의 Vertex AI(Gemini)로 부르면 된다.
"""
import base64, json, os, re, subprocess, sys, time, urllib.request, pathlib
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer

ROOT = pathlib.Path(__file__).resolve().parent
PROJECT = os.environ.get("GCP_PROJECT", "project-27d76f57-9b4b-43c1-aff")
MODEL = os.environ.get("GEMINI_MODEL", "gemini-3-flash-preview")
PORT = int(os.environ.get("PORT", "8765"))
LIVE = os.environ.get("GEMINI_LIVE") == "1"   # 기본은 예시 응답 (크레딧 안 씀). 실제 분석은 GEMINI_LIVE=1

MOCK = {
"room": {"furniture": [{"type": "sofa", "label": "회색 3인 소파", "x": -0.1, "z": -0.75, "size": "large"},
                       {"type": "table", "label": "원목 거실 테이블", "x": 0.15, "z": -0.1, "size": "medium"},
                       {"type": "cat_tower", "label": "캣타워", "x": 0.85, "z": -0.8, "size": "medium"},
                       {"type": "tv_stand", "label": "TV 장", "x": -0.85, "z": -0.85, "size": "large"},
                       {"type": "plant", "label": "몬스테라 화분", "x": -0.9, "z": 0.3, "size": "medium"},
                       {"type": "cable", "label": "바닥 멀티탭 전선", "x": -0.6, "z": -0.4, "size": "small"}],
         "hazards": [{"what": "소파 높이", "why": "토이 푸들은 뛰어내리다 슬개골을 다치기 쉬워요", "fix": "소파 앞에 강아지 계단을 두세요"},
                     {"what": "바닥 전선", "why": "어린 강아지는 전선을 씹을 수 있어요", "fix": "전선 정리함이나 커버로 가려 주세요"},
                     {"what": "몬스테라 화분", "why": "몬스테라는 개가 씹으면 입과 위가 자극될 수 있는 식물이에요", "fix": "강아지가 닿지 않는 곳으로 옮겨 주세요"}],
         "good": ["러그가 있어 미끄럼이 덜해요", "캣타워 아래 공간을 강아지 쉼터로 쓸 수 있어요"],
         "summary": "가구 6개를 찾았어요. 소파 계단과 전선 정리만 하면 안전해져요."},
"item": {"kind": "treat", "name": "닭가슴살 저키 (예시)", "ingredients": ["닭가슴살", "글리세린", "소르비톨"],
         "flags": [{"level": "caution", "text": "딱딱하고 길어서 작은 강아지는 잘게 잘라 주세요"}, {"level": "info", "text": "위험 성분(자일리톨·양파·포도 등)은 보이지 않아요"}],
         "fit": "잘 맞아요", "fit_reason": "보리가 좋아하는 닭고기라 훈련 보상으로 좋아요. 하루 간식은 2~3조각까지요.",
         "play_type": "", "how_to_play": [], "alternatives": ["더 부드러운 닭가슴살 큐브(이갈이 시기)"],
         "summary": "보리에게 잘 맞는 간식이에요. 잘게 잘라 주세요."},
"recipe": {"title": "닭가슴살 단호박 쿠키", "why": "보리가 잘 먹는 닭고기와 단호박으로, 좋아하는 말랑한 식감에 맞췄어요.",
           "ingredients": [{"name": "닭가슴살", "amount": "100g"}, {"name": "단호박(익힌 것)", "amount": "50g"}, {"name": "쌀가루", "amount": "2큰술"}],
           "steps": ["닭가슴살을 삶아 잘게 다져요", "익힌 단호박을 으깨 닭고기, 쌀가루와 섞어요", "동전 크기로 빚어 170도 오븐에서 15분 구워요", "완전히 식힌 뒤 줘요"],
           "serving": "하루 2~3개 (간식은 하루 칼로리의 10% 이내)", "storage": "냉장 3일, 냉동 2주",
           "cautions": ["소금·양념은 넣지 않아요", "처음엔 1개만 주고 변 상태를 봐요"]},
}

# 개에게 먹이면 안 되는 재료 (data/kb/toxic_foods.json + 소금·양념). 레시피에 나오면 거른다.
FORBIDDEN = ["소금", "간장", "된장", "고추장", "양파", "마늘", "대파", "쪽파", "부추", "포도", "건포도", "초콜릿", "카카오", "자일리톨",
             "마카다미아", "아보카도", "커피", "카페인", "알코올", "술", "설탕", "버터", "생 반죽", "이스트", "햄", "소시지", "베이컨"]
try:
    tf = json.loads((ROOT.parent / "data/kb/toxic_foods.json").read_text(encoding="utf-8"))
    for it in tf.get("items", []):
        if it.get("name"): FORBIDDEN.append(str(it["name"]).split("(")[0].strip())
        FORBIDDEN += [a for a in it.get("aliases", []) if isinstance(a, str) and len(a) >= 2]
except Exception:
    pass
FORBIDDEN = sorted({w.strip() for x in FORBIDDEN for w in re.split(r"[·,/]", x) if len(w.strip()) >= 2 and w.strip() not in ("기타 견과류", "짠 음식", "뼈", "줄기")}, key=len, reverse=True)

ROOM_TYPES = "sofa, table, chair, bed, cat_tower, stairs, shelf, tv_stand, plant, rug, cable, trash_can, toy_box, crate, door, window"

# 공식 출처로 확인한 기준 (data/kb). 프롬프트에 넣어서 AI가 이 기준으로 판단하게 한다.
def _kb(name):
    try: return json.loads((ROOT.parent / "data/kb" / name).read_text(encoding="utf-8"))
    except Exception: return {}
def plant_rule():
    d = _kb("toxic_plants.json")
    bad = ", ".join(f"{i['name']}({i['risk']})" for i in d.get("items", []))
    ok = ", ".join(i["name"] for i in d.get("safe_for_dogs", []))
    return (f"ASPCA 기준 개에게 독성 있는 식물: {bad}. 독성 없는 식물: {ok}. "
            "이 목록에 없는 식물은 독성을 단정하지 말고 '확인 필요'라고 해.")
def toy_rule():
    d = _kb("toy_safety.json")
    rules = [r["rule"] for k in ("size_rules", "material_rules", "habits") for r in d.get(k, [])]
    return "장난감 기준(PDSA·AKC·텍사스A&M 수의대): " + " / ".join(rules)
def supp_rule():
    d = _kb("supplement_limits.json")
    return ("영양제 기준(FEDIAF 2025): " + d.get("how_to_use", "") + " " + " ".join(d.get("checks", [])))

PROMPTS = {
"room": f"""이 사진은 반려견을 키울 집 내부야. 보이는 가구와 물건을 찾아서 3D 방에 비슷하게 배치할 수 있게 알려 주고, 강아지 안전 점검을 해 줘.
강아지 정보: {{pet}}
- furniture: 보이는 것만. type은 다음 중 하나: {ROOM_TYPES}. x는 사진 왼쪽 -1 ~ 오른쪽 1, z는 안쪽(벽) -1 ~ 앞쪽(카메라) 1. size는 small/medium/large.
- hazards: 이 강아지에게 위험할 수 있는 것 (높이, 미끄러운 바닥, 전선, 독성 식물, 삼킬 수 있는 작은 물건 등). 없으면 빈 배열.
- good: 이미 잘 되어 있는 점 1~3개.
- 식물: {plant_rule()}
- 추측이면 확신하는 척하지 말 것. 존댓말(~해요).
JSON만, 코드블록 없이:
{{"furniture":[{{"type":"sofa","label":"회색 소파","x":0.2,"z":-0.6,"size":"large"}}],"hazards":[{{"what":"","why":"","fix":""}}],"good":[""],"summary":"한 문장"}}""",
"item": f"""이 사진은 반려견 용품(사료, 간식, 영양제, 장난감 중 하나)이야. 포장지 글자나 모양을 보고 점검해 줘.
강아지 정보: {{pet}}
- 포장지에서 읽은 내용만 근거로 하고, 읽을 수 없는 건 "확인 불가"라고 해.
- 사료·간식·영양제: 원재료에서 개에게 위험한 성분(자일리톨, 양파, 마늘, 포도, 초콜릿 등)이 보이면 반드시 flags에 넣기. 나이·크기에 맞는지.
- 장난감: 이 강아지 크기에 삼킬 위험이 있는지, 어떤 놀이(씹기/노즈워크/터그/던지기/퍼즐)에 해당하는지, 어떻게 놀아 주면 좋은지.
- {toy_rule()}
- {supp_rule()}
- alternatives: 더 맞는 대안이 있으면 '종류'로 제안 (특정 브랜드 광고 금지).
- 약 용량, 진단은 쓰지 말 것. 존댓말(~해요).
JSON만, 코드블록 없이:
{{"kind":"food|treat|supplement|toy|other","name":"읽은 제품명 또는 설명","ingredients":["읽은 원재료 일부"],"flags":[{{"level":"danger|caution|info","text":""}}],"fit":"잘 맞아요|확인 필요|맞지 않아요","fit_reason":"","play_type":"","how_to_play":[""],"alternatives":[""],"summary":"한 문장"}}""",
"recipe": """반려견 수제 간식 레시피를 하나 만들어 줘.
강아지 정보: {pet}
좋아하는 재료: {likes}
잘 안 먹는 재료: {dislikes}
좋아하는 식감: {texture}
규칙:
- 소금, 간장 등 양념과 설탕은 절대 넣지 않음 (개는 사료로 필요한 나트륨을 이미 먹음).
- 양파·마늘·파·포도·초콜릿·자일리톨·마카다미아·아보카도·카페인·알코올 금지.
- 간식은 하루 칼로리의 10% 이내라고 안내.
- 잘 안 먹는 재료는 쓰지 말고 좋아하는 재료 위주로.
- 처음 먹는 재료는 조금만 주고 반응을 보라고 안내. 존댓말(~해요).
JSON만, 코드블록 없이:
{"title":"","why":"이 강아지에게 맞춘 이유 한 문장","ingredients":[{"name":"","amount":""}],"steps":[""],"serving":"","storage":"","cautions":[""]}""",
}

_tok = {"v": None, "t": 0}
def token():
    if time.time() - _tok["t"] > 1800:
        gc = "gcloud.cmd" if sys.platform == "win32" else "gcloud"
        _tok["v"] = subprocess.run([gc, "auth", "print-access-token"], capture_output=True, text=True).stdout.strip()
        _tok["t"] = time.time()
    return _tok["v"]

def gemini(prompt, image_b64=None, mime="image/jpeg"):
    parts = ([{"inlineData": {"mimeType": mime, "data": image_b64}}] if image_b64 else []) + [{"text": prompt}]
    body = {"contents": [{"role": "user", "parts": parts}], "generationConfig": {"temperature": 0.3, "responseMimeType": "application/json"}}
    url = f"https://aiplatform.googleapis.com/v1/projects/{PROJECT}/locations/global/publishers/google/models/{MODEL}:generateContent"
    last = None
    for t in range(4):
        try:
            req = urllib.request.Request(url, data=json.dumps(body).encode(), headers={"Authorization": "Bearer " + token(), "Content-Type": "application/json"})
            r = json.loads(urllib.request.urlopen(req, timeout=120).read())
            txt = "".join(p.get("text", "") for p in r["candidates"][0]["content"]["parts"])
            return json.loads(re.search(r"\{.*\}", txt, re.S).group(0))
        except urllib.error.HTTPError as e:
            last = f"HTTP {e.code}"
            if e.code not in (429, 500, 503): break
            time.sleep(4 * (t + 1))
        except Exception as e:
            last = str(e); time.sleep(1)
    raise RuntimeError(last or "Gemini 호출 실패")

def bad_words(recipe):
    text = json.dumps({k: recipe.get(k) for k in ("ingredients", "steps")}, ensure_ascii=False)
    hits = [w for w in FORBIDDEN if w in text and not re.search(re.escape(w) + r"\s*(없|빼|넣지|금지|X)", text)]
    return hits

class H(SimpleHTTPRequestHandler):
    def __init__(self, *a, **k): super().__init__(*a, directory=str(ROOT), **k)
    def log_message(self, f, *a):
        if self.command == "POST": sys.stderr.write("%s %s\n" % (self.path, f % a))
    def end_headers(self):
        self.send_header("Cache-Control", "no-store"); super().end_headers()
    def _json(self, code, obj):
        b = json.dumps(obj, ensure_ascii=False).encode()
        self.send_response(code); self.send_header("Content-Type", "application/json; charset=utf-8"); self.send_header("Content-Length", str(len(b))); self.end_headers(); self.wfile.write(b)
    def do_POST(self):
        kind = self.path.rstrip("/").split("/")[-1]
        if kind not in PROMPTS: return self._json(404, {"error": "unknown"})
        n = int(self.headers.get("Content-Length", 0))
        if n > 12_000_000: return self._json(413, {"error": "사진이 너무 커요"})
        try: req = json.loads(self.rfile.read(n) or b"{}")
        except Exception: return self._json(400, {"error": "bad json"})
        pet = json.dumps(req.get("pet", {}), ensure_ascii=False)[:600]
        img, mime = None, "image/jpeg"
        if kind in ("room", "item"):
            m = re.match(r"data:(image/[a-z+]+);base64,(.*)", req.get("image", ""), re.S)
            if not m: return self._json(400, {"error": "사진이 없어요"})
            mime, img = m.group(1), m.group(2)
        p = PROMPTS[kind].replace("{pet}", pet)
        if kind == "recipe":
            p = p.replace("{likes}", ", ".join(req.get("likes", []))[:200] or "모름").replace("{dislikes}", ", ".join(req.get("dislikes", []))[:200] or "없음").replace("{texture}", str(req.get("texture", "모름"))[:40])
        if not LIVE:
            out = dict(MOCK[kind]); out["_mock"] = True
            return self._json(200, out)
        try:
            out = gemini(p, img, mime)
            if kind == "recipe":
                hits = bad_words(out)
                if hits:   # 금지 재료가 나오면 한 번 더 만들고, 그래도 나오면 돌려주지 않는다
                    out = gemini(p + f"\n주의: 앞선 답에 금지 재료({', '.join(hits)})가 있었어. 빼고 다시.")
                    if bad_words(out): return self._json(422, {"error": "안전한 레시피를 만들지 못했어요. 다시 시도해 주세요."})
            out["_model"] = MODEL
            return self._json(200, out)
        except Exception as e:
            return self._json(502, {"error": f"분석 실패: {e}"})

if __name__ == "__main__":
    print(f"http://127.0.0.1:{PORT}  ({'Gemini ' + MODEL if LIVE else '예시 응답 모드 - 크레딧 안 씀'})")
    ThreadingHTTPServer(("127.0.0.1", PORT), H).serve_forever()
