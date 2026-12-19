"""전국 동물병원 인허가 CSV(지방행정 인허가 데이터)를 앱용 JSON으로 바꾼다.

원본 받기 (사람이 직접): https://www.data.go.kr/data/15155679/standard.do 의 URL
  -> https://file.localdata.go.kr/file/animal_hospitals/info 에서 CSV 다운로드 (이용허락 제한 없음)
  같은 곳에서 동물약국, 동물미용업, 동물위탁관리업도 받을 수 있다.

사용: python data/scripts/import_hospitals.py <받은CSV> [hospitals]
- 영업 중인 곳만 남기고 이름, 주소, 전화, 좌표(EPSG:5174 → 위경도)를 저장한다.
- 이름에 '24시'가 들어가면 is_24h_by_name = true (진료 시간 데이터는 원본에 없다. 확인 필요 표시).
"""
import csv, io, json, pathlib, re, sys

OUT = pathlib.Path(__file__).resolve().parents[1] / "public"


def biz_phone(p):
    """개인 휴대폰(010 등)으로 보이는 번호는 저장하지 않는다"""
    p = (p or "").strip()
    return None if re.sub(r"\D", "", p).startswith(("010", "011", "016", "017", "018", "019")) else (p or None)

def read_csv(path):
    raw = pathlib.Path(path).read_bytes()
    for enc in ("utf-8-sig", "cp949"):
        try:
            return list(csv.DictReader(io.StringIO(raw.decode(enc))))
        except UnicodeDecodeError:
            continue
    raise SystemExit("인코딩을 알 수 없어요")


def to_wgs84(x, y):
    try:
        from pyproj import Transformer
    except ImportError:
        return None, None
    t = to_wgs84.t = getattr(to_wgs84, "t", None) or Transformer.from_crs("EPSG:5174", "EPSG:4326", always_xy=True)
    lon, lat = t.transform(float(x), float(y))
    return round(lat, 6), round(lon, 6)


def pick(row, *names):
    for n in names:
        if row.get(n):
            return row[n].strip()
    return ""


def main(path, name="hospitals"):
    rows = read_csv(path)
    out = []
    for r in rows:
        status = pick(r, "영업상태명", "상세영업상태명")
        if status and "영업" not in status and "정상" not in status:
            continue
        nm = pick(r, "사업장명")
        if pick(r, "폐업일자"):
            continue
        x, y = pick(r, "좌표정보(x)", "좌표정보(X)", "좌표정보x(epsg5174)"), pick(r, "좌표정보(y)", "좌표정보(Y)", "좌표정보y(epsg5174)")
        lat = lon = None
        if x and y:
            lat, lon = to_wgs84(x, y)
        out.append({
            "name": nm,
            "address_road": pick(r, "도로명전체주소", "소재지도로명주소", "도로명주소"),
            "address_lot": pick(r, "소재지전체주소", "소재지지번주소", "지번주소"),
            "phone": biz_phone(pick(r, "소재지전화", "전화번호")),
            "lat": lat, "lon": lon,
            "licensed": pick(r, "인허가일자"),
            "kind": pick(r, "상세업무구분명"),
            "is_24h_by_name": bool(re.search(r"24\s*시|24h|24H|이십사", nm)),
        })
    OUT.mkdir(exist_ok=True)
    (OUT / f"{name}.json").write_text(json.dumps({"source": "행정안전부 지방행정 인허가 데이터 (이용허락 제한 없음)", "fetched": __import__("time").strftime("%Y-%m-%d"), "count": len(out), "items": out}, ensure_ascii=False, indent=1), encoding="utf-8")
    print(name, len(out), "open,", sum(o["is_24h_by_name"] for o in out), "with 24h in name")


if __name__ == "__main__":
    main(*sys.argv[1:])
