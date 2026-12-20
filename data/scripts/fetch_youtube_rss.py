"""채널 목록(videos/channels.json)의 최신 영상을 유튜브 공식 RSS로 받아 videos/videos.json에 쌓는다.

API 키가 필요 없고, 채널마다 최근 15개만 나온다. 매일 돌리면 목록이 계속 쌓인다.
영상 내용은 저장하지 않고 제목, 링크, 썸네일, 날짜만 저장한다 (앱에서는 임베드로 재생).
사용: python data/scripts/fetch_youtube_rss.py
"""
import json, pathlib, urllib.request, xml.etree.ElementTree as ET

ROOT = pathlib.Path(__file__).resolve().parents[1] / "videos"
NS = {"a": "http://www.w3.org/2005/Atom", "yt": "http://www.youtube.com/xml/schemas/2015", "m": "http://search.yahoo.com/mrss/"}


def fetch(channel_id):
    url = f"https://www.youtube.com/feeds/videos.xml?channel_id={channel_id}"
    root = ET.fromstring(urllib.request.urlopen(url, timeout=20).read())
    for e in root.findall("a:entry", NS):
        vid = e.find("yt:videoId", NS).text
        yield {
            "video_id": vid,
            "title": e.find("a:title", NS).text,
            "url": f"https://www.youtube.com/watch?v={vid}",
            "thumbnail": f"https://i.ytimg.com/vi/{vid}/hqdefault.jpg",
            "published": e.find("a:published", NS).text,
            "channel_id": channel_id,
        }


def tag(title, topics):
    return [k for k, words in topics.items() if any(w in title for w in words)]


def main():
    cfg = json.loads((ROOT / "channels.json").read_text(encoding="utf-8"))
    out_path = ROOT / "videos.json"
    videos = {v["video_id"]: v for v in json.loads(out_path.read_text(encoding="utf-8"))} if out_path.exists() else {}
    for ch in cfg["channels"]:
        if not ch.get("channel_id"):
            continue
        for v in fetch(ch["channel_id"]):
            v["channel"] = ch["name"]
            v["topics"] = tag(v["title"], cfg["topics"])
            videos[v["video_id"]] = v
    rows = sorted(videos.values(), key=lambda v: v["published"], reverse=True)
    out_path.write_text(json.dumps(rows, ensure_ascii=False, indent=1), encoding="utf-8")
    print(len(rows), "videos")


if __name__ == "__main__":
    main()
