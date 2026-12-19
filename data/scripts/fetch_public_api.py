"""공공데이터포털 API로 반려동물 데이터를 받아 data/public/에 저장한다.

인증키는 환경변수 DATA_GO_KR_KEY로만 받는다 (저장소와 앱에 넣지 않는다).
data.go.kr에서 아래 API마다 '활용신청'을 해야 키가 통한다 (403이면 신청이 안 된 것).

  rescue    구조동물 조회 서비스        https://www.data.go.kr/data/15098931/openapi.do
  shelters  (구조동물 조회 서비스의 보호소 목록)
  kinds     (구조동물 조회 서비스의 품종 코드)
  pettour   한국관광공사 반려동물 동반여행  https://www.data.go.kr/data/15135102/openapi.do

사용: DATA_GO_KR_KEY=... python data/scripts/fetch_public_api.py rescue pettour
"""
import json, os, pathlib, sys, time, urllib.parse, urllib.request

OUT = pathlib.Path(__file__).resolve().parents[1] / "public"
KEY = os.environ.get("DATA_GO_KR_KEY", "")
RESCUE = "https://apis.data.go.kr/1543061/abandonmentPublicService_v2"
PETTOUR = "https://apis.data.go.kr/B551011/KorPetTourService2"


def call(url, params):
    q = url + "?serviceKey=" + KEY + "&" + urllib.parse.urlencode(params)
    for attempt in range(3):
        try:
            return json.loads(urllib.request.urlopen(q, timeout=30).read())
        except urllib.error.HTTPError as e:
            if e.code in (401, 403):
                sys.exit(f"{url}: {e.code} - data.go.kr에서 이 API를 활용신청했는지 확인하세요")
            time.sleep(2 * (attempt + 1))
    raise RuntimeError(url)


def items(body):
    it = (((body.get("response") or {}).get("body") or {}).get("items") or {})
    it = it.get("item", []) if isinstance(it, dict) else it
    return it if isinstance(it, list) else [it]


def paged(url, params, rows=1000, limit=100000):
    out, page = [], 1
    while len(out) < limit:
        b = call(url, {**params, "numOfRows": rows, "pageNo": page, "_type": "json"})
        got = items(b)
        out += got
        total = int(((b.get("response") or {}).get("body") or {}).get("totalCount") or 0)
        if not got or len(out) >= total:
            break
        page += 1
        time.sleep(0.3)
    return out


def shelters():
    # 보호소 목록은 시도(upr_cd)와 시군구(org_cd)를 같이 줘야 나와요
    out = []
    for sido in paged(f"{RESCUE}/sido_v2", {}):
        for sgg in paged(f"{RESCUE}/sigungu_v2", {"upr_cd": sido["orgCd"]}):
            for sh in paged(f"{RESCUE}/shelter_v2", {"upr_cd": sido["orgCd"], "org_cd": sgg["orgCd"]}):
                out.append({**sh, "sido": sido["orgdownNm"], "sigungu": sgg["orgdownNm"]})
            time.sleep(0.15)
    return out


DROP = {"careOwnerNm", "chargeNm", "officetel", "divisionNm"}  # 담당자 이름 등 개인정보는 저장 안 함


def save(name, rows, source):
    rows = [{k: v for k, v in r.items() if k not in DROP} for r in rows]
    OUT.mkdir(exist_ok=True)
    (OUT / f"{name}.json").write_text(json.dumps({"source": source, "fetched": time.strftime("%Y-%m-%d"), "count": len(rows), "items": rows}, ensure_ascii=False, indent=1), encoding="utf-8")
    print(name, len(rows))


JOBS = {
    "rescue": lambda: save("rescue_dogs", paged(f"{RESCUE}/abandonmentPublic_v2", {"upkind": "417000", "state": "protect"}), "농림축산식품부 농림축산검역본부_구조동물 조회 서비스"),
    "shelters": lambda: save("shelters", shelters(), "농림축산식품부 농림축산검역본부_구조동물 조회 서비스 (보호소)"),
    "kinds": lambda: save("dog_kind_codes", paged(f"{RESCUE}/kind_v2", {"up_kind_cd": "417000"}), "농림축산식품부 농림축산검역본부_구조동물 조회 서비스 (품종)"),
    "pettour": lambda: save("pet_places", paged(f"{PETTOUR}/areaBasedList2", {"MobileOS": "ETC", "MobileApp": "Petorial"}), "한국관광공사_반려동물 동반여행 서비스"),
}

if __name__ == "__main__":
    if not KEY:
        sys.exit("DATA_GO_KR_KEY 환경변수가 없어요")
    for job in sys.argv[1:] or JOBS:
        JOBS[job]()
