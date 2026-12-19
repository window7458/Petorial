import re
"""data.go.kr에서 사람이 직접 받은 파일을 앱용 JSON으로 바꾼다.

사용: python data/scripts/import_datagokr_files.py <받은 파일 폴더>
- 행정구역별 반려동물등록 개체 수 현황 → public/registration_by_region.json
- 전국 문화 여가 활동 시설(액티비티) → 반려동물 출입 가능(Y)만 public/pet_friendly_places.json
- 동물등록 분실신고는 신고자 정보가 있어서 저장하지 않는다.
"""
import csv, io, json, pathlib, sys, time

OUT = pathlib.Path(__file__).resolve().parents[1] / "public"


def rows(path):
    b = path.read_bytes()
    for enc in ("utf-8-sig", "cp949"):
        try:
            return list(csv.DictReader(io.StringIO(b.decode(enc))))
        except UnicodeDecodeError:
            pass
    raise SystemExit(f"인코딩을 알 수 없어요: {path}")


def save(name, source, items):
    OUT.mkdir(exist_ok=True)
    (OUT / f"{name}.json").write_text(json.dumps({"source": source, "fetched": time.strftime("%Y-%m-%d"), "count": len(items), "items": items}, ensure_ascii=False, indent=1), encoding="utf-8")
    print(name, len(items))


def main(folder):
    folder = pathlib.Path(folder)
    for f in folder.iterdir():
        if "반려동물등록 개체 수" in f.name:
            items = [{"sido": r["시도"], "sigungu": r["시군구"], "dogs": int(r["개등록 누계"] or 0), "cats": int(r["고양이등록 누계"] or 0), "total": int(r["총 등록 누계"] or 0)} for r in rows(f)]
            save("registration_by_region", f"농림축산검역본부 행정구역별 반려동물등록 개체 수 현황 ({f.stem.split('_')[-1]})", items)
        elif "문화 여가 활동 시설" in f.name:
            seen, items = set(), []
            for r in rows(f):
                if r.get("애완동물 출입 여부") != "Y":
                    continue
                key = (r["시설명"], r["도로명주소"])
                if key in seen:
                    continue
                seen.add(key)
                items.append({"name": r["시설명"], "category": " > ".join(x for x in (r["카테고리1"], r["카테고리2"], r["카테고리3"]) if x),
                              "sido": r["시도 명칭"], "sigungu": r["시군구 명칭"], "address": r["도로명주소"] or r["지번주소"],
                              "lat": float(r["위도"]) if r["위도"] else None, "lon": float(r["경도"]) if r["경도"] else None,
                              "phone": (None if re.sub(r"\D", "", r["시설 전화번호"] or "").startswith("01") else r["시설 전화번호"]), "parking": r.get("주차장 여부") == "Y", "updated": r.get("최종작성일", "")})
            save("pet_friendly_places", f"한국문화정보원 전국 문화 여가 활동 시설 데이터 ({f.stem.split('_')[-1]}), 반려동물 출입 가능만", items)


if __name__ == "__main__":
    main(sys.argv[1])
