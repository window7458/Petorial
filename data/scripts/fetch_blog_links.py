"""네이버 검색 API(블로그)로 주제별 글 '링크'만 모은다. 글 본문은 가져오지 않는다.

키: https://developers.naver.com 에서 애플리케이션 등록 → 검색 API 사용 (하루 25,000회 무료)
환경변수 NAVER_CLIENT_ID, NAVER_CLIENT_SECRET 로만 받는다.
결과는 팀이 보고 믿을 만한 글만 골라 앱에 링크로 넣는다 (검수 전에는 노출하지 않음).
사용: python data/scripts/fetch_blog_links.py
"""
import json, os, pathlib, re, sys, time, urllib.parse, urllib.request

OUT = pathlib.Path(__file__).resolve().parents[1] / "blogs"
QUERIES = {
    "separation_anxiety": "강아지 분리불안 훈련 수의사",
    "potty": "강아지 배변훈련 방법",
    "puppy_first_week": "강아지 입양 첫날 첫주",
    "vaccination": "강아지 예방접종 시기 수의사",
    "toxic_food": "강아지 먹으면 안되는 음식 수의사",
    "heatstroke": "강아지 열사병 응급처치",
    "senior": "노령견 관리 수의사",
    "walk": "강아지 산책 줄당김 교정",
    "barking": "강아지 짖음 교정",
    "costs": "강아지 1년 양육비 정리",
}


def search(q, n=50):
    req = urllib.request.Request("https://openapi.naver.com/v1/search/blog.json?" + urllib.parse.urlencode({"query": q, "display": n, "sort": "sim"}),
                                 headers={"X-Naver-Client-Id": os.environ["NAVER_CLIENT_ID"], "X-Naver-Client-Secret": os.environ["NAVER_CLIENT_SECRET"]})
    return json.loads(urllib.request.urlopen(req, timeout=20).read())["items"]


def clean(s):
    return re.sub(r"<[^>]+>", "", s)


def main():
    if not os.environ.get("NAVER_CLIENT_ID"):
        sys.exit("NAVER_CLIENT_ID / NAVER_CLIENT_SECRET 환경변수가 없어요")
    OUT.mkdir(exist_ok=True)
    for topic, q in QUERIES.items():
        rows = [{"title": clean(i["title"]), "url": i["link"], "blogger": i["bloggername"], "date": i["postdate"], "reviewed": False} for i in search(q)]
        (OUT / f"{topic}.json").write_text(json.dumps({"query": q, "items": rows}, ensure_ascii=False, indent=1), encoding="utf-8")
        print(topic, len(rows))
        time.sleep(0.2)


if __name__ == "__main__":
    main()
