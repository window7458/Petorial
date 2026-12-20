"""견종 데이터(data/breeds.json)를 만든다. API 키가 필요 없다.

1. 수치·특성: github.com/tmfilho/akcdata (AKC 견종 페이지에서 뽑은 277종, MIT)
   - 키, 몸무게, 수명, 그룹, 털 빠짐, 미용, 활동량, 훈련 난이도, 성격 점수만 쓴다.
   - AKC 소개 문장(description)은 저작물이라 버린다.
2. 한국어 이름·원산지: 위키데이터 (CC0)
3. 한국어 요약: 한국어 위키백과 요약 API (CC BY-SA 4.0, 출처 표시 필요)

사용: python data/scripts/build_breeds.py
"""
import csv, io, json, pathlib, re, time, urllib.parse, urllib.request

OUT = pathlib.Path(__file__).resolve().parents[1] / "breeds.json"
UA = {"User-Agent": "PetorialDataCollector/0.1 (student project; github.com/window7458/Petorial)"}
AKC_CSV = "https://raw.githubusercontent.com/tmfilho/akcdata/master/data/akc-data-latest.csv"
SPARQL = """SELECT ?breed ?en ?ko ?origin ?enwiki ?kowiki WHERE {
  ?breed wdt:P31 wd:Q39367 .
  OPTIONAL { ?breed rdfs:label ?en FILTER(lang(?en)="en") }
  OPTIONAL { ?breed rdfs:label ?ko FILTER(lang(?ko)="ko") }
  OPTIONAL { ?breed wdt:P495 ?o . ?o rdfs:label ?origin FILTER(lang(?origin)="ko") }
  OPTIONAL { ?kowiki schema:about ?breed ; schema:isPartOf <https://ko.wikipedia.org/> }
  OPTIONAL { ?enwiki schema:about ?breed ; schema:isPartOf <https://en.wikipedia.org/> }
}"""
# 위키데이터에 한국어 이름이 없거나 다르게 매칭되는 인기 견종
KO_FIX = {"Poodle (Toy)": "토이 푸들", "Poodle (Miniature)": "미니어처 푸들", "Poodle (Standard)": "스탠더드 푸들",
          "Pomeranian": "포메라니안", "Bichon Frise": "비숑 프리제", "Doberman Pinscher": "도베르만",
          "Russell Terrier": "러셀 테리어", "Parson Russell Terrier": "파슨 러셀 테리어",
          "English Cocker Spaniel": "잉글리시 코커 스패니얼", "Cocker Spaniel": "아메리칸 코커 스패니얼"}
EXTRA = [("풍산개", "Pungsan dog", "풍산개", ["조선민주주의인민공화국"]), ("동경이", "Donggyeongi", "동경이", ["대한민국"]),
         ("믹스견", "Mixed-breed dog", "잡종견", [])]


def get(url, headers=UA):
    for wait in (0, 3, 10, 30):
        time.sleep(wait)
        try:
            return urllib.request.urlopen(urllib.request.Request(url, headers=headers), timeout=60).read()
        except urllib.error.HTTPError as e:
            if e.code not in (429, 503):
                raise
    raise RuntimeError("rate limited: " + url)


def norm(s):
    return re.sub(r"[^a-z]", "", (s or "").lower().replace("dog", ""))


def num(v):
    try:
        return round(float(v), 1)
    except (TypeError, ValueError):
        return None


def wikidata():
    url = "https://query.wikidata.org/sparql?" + urllib.parse.urlencode({"query": SPARQL, "format": "json"})
    W = {}
    for x in json.loads(get(url))["results"]["bindings"]:
        q = x["breed"]["value"].rsplit("/", 1)[1]
        e = W.setdefault(q, {"wikidata": q, "name_en": x.get("en", {}).get("value"), "name_ko": x.get("ko", {}).get("value"),
                             "origin_ko": set(), "kowiki": x.get("kowiki", {}).get("value"), "enwiki": x.get("enwiki", {}).get("value")})
        if "origin" in x:
            e["origin_ko"].add(x["origin"]["value"])
    return W


def ko_summary(kowiki):
    title = kowiki.rsplit("/", 1)[1]
    j = json.loads(get("https://ko.wikipedia.org/api/rest_v1/page/summary/" + title))
    time.sleep(1.0)
    return j.get("extract"), j.get("title")


def main():
    W = wikidata()
    by = {}
    for e in W.values():
        for n in (e["name_en"], e["enwiki"] and urllib.parse.unquote(e["enwiki"].rsplit("/", 1)[1]).replace("_", " ")):
            if n:
                by.setdefault(norm(n), e)
    out = []
    for r in csv.DictReader(io.StringIO(get(AKC_CSV).decode("utf-8"))):
        n = r[""]
        e = by.get(norm(n)) or {}
        out.append({
            "name_en": n, "name_ko": KO_FIX.get(n) or e.get("name_ko"), "wikidata": e.get("wikidata"),
            "origin_ko": sorted(e.get("origin_ko", [])), "kowiki": e.get("kowiki"), "enwiki": e.get("enwiki"),
            "akc_group": r["group"] or None, "popularity_rank_us": int(r["popularity"]) if r["popularity"].isdigit() else None,
            "height_cm": [num(r["min_height"]), num(r["max_height"])], "weight_kg": [num(r["min_weight"]), num(r["max_weight"])],
            "life_years": [num(r["min_expectancy"]), num(r["max_expectancy"])],
            "temperament_en": [t.strip() for t in r["temperament"].split(",") if t.strip()],
            **{k: {"score": num(r[f"{src}_value"]), "label_en": r[f"{src}_category"] or None}
               for k, src in [("grooming", "grooming_frequency"), ("shedding", "shedding"), ("energy", "energy_level"),
                              ("trainability", "trainability"), ("demeanor", "demeanor")]},
        })
    have = {o["wikidata"] for o in out if o["wikidata"]}
    names = {o["name_ko"] for o in out}
    for e in W.values():  # 한국 토종견 등 AKC에 없는 견종
        if e["wikidata"] not in have and e["name_ko"] and e["name_ko"] not in names and e["origin_ko"] & {"대한민국", "조선민주주의인민공화국"}:
            out.append({"name_en": e["name_en"], "name_ko": e["name_ko"], "wikidata": e["wikidata"], "origin_ko": sorted(e["origin_ko"]),
                        "kowiki": e["kowiki"], "enwiki": e["enwiki"]})
            names.add(e["name_ko"])
    for ko, en, wiki, origin in EXTRA:
        if ko not in names:
            out.append({"name_en": en, "name_ko": ko, "origin_ko": origin, "kowiki": "https://ko.wikipedia.org/wiki/" + urllib.parse.quote(wiki)})
    for o in out:
        if o.get("kowiki"):
            try:
                _, o["kowiki_title"] = ko_summary(o["kowiki"])  # 본문은 CC BY-SA라 저장하지 않고 링크만
            except Exception:
                pass
    doc = {"sources": {
        "traits": "github.com/tmfilho/akcdata (MIT) - AKC 견종 정보에서 추출한 수치. 소개 문장은 제외",
        "names": "Wikidata (CC0)",
        "kowiki": "한국어 위키백과 문서 링크만 저장 (본문은 CC BY-SA라 넣지 않음)"},
        "score_note": "score는 0~1 (AKC 5단계를 0.2 간격으로 바꾼 값). label_en은 AKC 분류명",
        "count": len(out), "breeds": out}
    OUT.write_text(json.dumps(doc, ensure_ascii=False, indent=1), encoding="utf-8")
    print(len(out), "breeds,", sum(1 for o in out if o.get("name_ko")), "Korean names,", sum(1 for o in out if o.get("kowiki")), "kowiki links")


if __name__ == "__main__":
    main()
