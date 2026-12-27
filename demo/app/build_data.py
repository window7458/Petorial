"""data/ 에서 웹 앱(demo/app)이 쓰는 작은 JSON을 다시 만들어요.
GitHub Pages는 demo/ 만 배포해서 ../data/ 를 직접 읽을 수 없어요.
실행: python demo/app/build_data.py
"""
import json
import re
from pathlib import Path

OUT = Path(__file__).resolve().parent / "data"
DATA = Path(__file__).resolve().parents[2] / "data"

# 3D 체험판 id -> breeds.json 영어 이름 (mix 는 견종 자료가 없어요)
IDS = {
    "beagle": "Beagle", "bichon": "Bichon Frise", "bordercollie": "Border Collie",
    "chihuahua": "Chihuahua", "corgi": "Pembroke Welsh Corgi", "dachshund": "Dachshund",
    "frenchie": "French Bulldog", "golden": "Golden Retriever", "jindo": "Jindo",
    "labrador": "Labrador Retriever", "maltese": "Maltese", "pomeranian": "Pomeranian",
    "poodle": "Poodle (Toy)", "samoyed": "Samoyed", "schnauzer": "Miniature Schnauzer",
    "shiba": "Shiba Inu", "shihtzu": "Shih Tzu", "spitz": "Japanese Spitz",
    "yorkie": "Yorkshire Terrier",
}
# breeds.json 에 한글 이름이 없거나 3D 체험판 표기와 맞추는 이름
KO = {"Jindo": "진돗개", "Poodle (Toy)": "토이 푸들"}
# korea_law.json 의 맹견 5종
DANGEROUS = {"Tosa", "Tosa Inu", "American Pit Bull Terrier", "American Staffordshire Terrier",
             "Staffordshire Bull Terrier", "Rottweiler"}


def load(path):
    return json.loads((DATA / path).read_text(encoding="utf-8"))


def dump(name, obj):
    path = OUT / name
    path.write_text(json.dumps(obj, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(name, path.stat().st_size, "bytes")


def breeds():
    src = load("breeds.json")
    by_en = {v: k for k, v in IDS.items()}
    missing = set(IDS.values()) - {b["name_en"] for b in src["breeds"]}
    assert not missing, f"breeds.json 에 없는 견종: {missing}"
    out = []
    for b in src["breeds"]:
        en = b["name_en"]
        if en in ("Korean Jindo Dog", "Mixed-breed dog"):  # 진돗개는 수치가 있는 'Jindo' 로 합침
            continue
        item = {"en": en, "ko": KO.get(en) or b.get("name_ko")}
        if en in by_en:
            item["id"] = by_en[en]
        if en in DANGEROUS:
            item["danger"] = True
        for key, short in (("weight_kg", "w"), ("life_years", "life")):
            if b.get(key):
                item[short] = b[key]
        for key, short in (("energy", "e"), ("shedding", "s"), ("grooming", "g"),
                           ("trainability", "t"), ("demeanor", "d")):
            score = (b.get(key) or {}).get("score")
            if score is not None:
                item[short] = score
        if b.get("popularity_rank_us"):
            item["rank"] = b["popularity_rank_us"]
        out.append(item)
    dump("breeds.json", {
        "source": [
            {"title": "akcdata (MIT, AKC 견종 정보에서 추출)", "url": "https://github.com/tmfilho/akcdata"},
            {"title": "Wikidata (CC0) - 견종 이름", "url": "https://www.wikidata.org"},
        ],
        "breeds": out,
    })


def care():
    kb = {n: load(f"kb/{n}.json") for n in (
        "korea_law", "vaccination", "socialization", "toxic_foods",
        "separation_anxiety", "heat_safety", "korea_stats")}
    chunks = {}
    for line in (DATA / "kb/chatbot/chunks.jsonl").read_text(encoding="utf-8").splitlines():
        c = json.loads(line)
        if c["id"] in ("care_first_days", "care_puppy_feed", "care_crate"):
            chunks[c["id"]] = {k: c[k] for k in ("title", "text", "sources", "needs_vet_review")}
    kb["chunks"] = chunks
    dump("care.json", kb)


# 보호소가 아니라 맡아 관리하는 기관 이름: 목록 뒤로 보내고 화면에 따로 표시해요
OFFICE = re.compile(r"수의사회|구청|시청|군청|도청|면사무소|읍사무소|주민센터")


def shelters():
    src = load("public/shelters.json")
    tree = {}
    for x in src["items"]:  # 원본에 같은 보호소가 여러 번 있어서 이름으로 합쳐요
        name = x["careNm"].strip()
        key = re.sub(r"\s|\(주\)|㈜|주식회사|사단법인|\(사\)", "", name)  # 띄어쓰기·법인 표기만 다른 것도 같은 곳
        tree.setdefault(x["sido"], {}).setdefault(x["sigungu"], {}).setdefault(key, name)
    tree = {s: {g: sorted(n.values(), key=lambda t: (bool(OFFICE.search(t)), t)) for g, n in sorted(v.items())} for s, v in sorted(tree.items())}
    reg = load("public/registration_by_region.json")
    dogs = {}
    for x in reg["items"]:
        if x["sigungu"]:
            dogs[f'{x["sido"]} {x["sigungu"]}'] = x["dogs"]
    dump("shelters.json", {
        "source": src["source"], "fetched": src["fetched"], "tree": tree,
        "registration": {"source": reg["source"], "asOf": "2022-12-31", "dogs": dogs},
    })


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    breeds()
    care()
    shelters()
