# -*- coding: utf-8 -*-
"""data/ 의 자료를 demo/chat/data/ 로 옮겨요. GitHub Pages는 demo/ 만 내보내서 필요해요.
실행: python demo/chat/build_data.py
"""
import json, os, re, shutil

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
SRC = os.path.join(ROOT, 'data')
OUT = os.path.join(HERE, 'data')


def load(*p):
    with open(os.path.join(SRC, *p), encoding='utf-8') as f:
        return json.load(f)


def dump(name, obj):
    path = os.path.join(OUT, name)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        json.dump(obj, f, ensure_ascii=False, separators=(',', ':'))
    return os.path.getsize(path)


def sec(h, items):
    return {'h': h, 'items': [i for i in items if i]}


def reference_sections(cid):
    """kb/*.json 을 화면에 보여 줄 소제목 + 목록으로 바꿔요 (문장은 원본 그대로)."""
    if cid == 'kb_body_language':
        d = load('kb', 'body_language.json')
        mood = [('good', '편안할 때'), ('neutral', '상황을 함께 봐야 해요'), ('caution', '주의할 신호'),
                ('stress', '불편하다는 신호'), ('danger', '위험 신호')]
        out = [sec('먼저 알아 두세요', [d.get('principle')])]
        for key, label in mood:
            out.append(sec(label, [f"{s['signal']}: {s['meaning']}" for s in d['signals'] if s.get('mood') == key]))
        return [s for s in out if s['items']]
    if cid == 'kb_first_aid_general':
        d = load('kb', 'first_aid_general.json')
        return [sec('기본 순서', d['steps']), sec('바로 병원에 가야 할 때', d['go_now_triggers']),
                sec('응급 상자', [', '.join(d['kit'])])]
    if cid == 'kb_heat_safety':
        d = load('kb', 'heat_safety.json')
        return [sec('열사병 신호', d['heatstroke_signs']), sec('응급처치', d['first_aid']),
                sec('산책할 때', d['walking']), sec('특히 조심해야 하는 개', d['high_risk']),
                sec('발바닥 화상 신호', d['paw_burn_signs'])]
    if cid == 'kb_korea_law':
        d = load('kb', 'korea_law.json')
        return [sec(x['title'], [x.get('text'), '과태료: ' + x['penalty'] if x.get('penalty') else None,
                                 '금액과 세부 내용은 현행 법령 확인이 더 필요해요.' if x.get('needs_check') else None])
                for x in d['duties']]
    if cid == 'kb_korea_stats':
        d = load('kb', 'korea_stats.json')
        return [sec(f"{d['year']}년 통계", [f"{x['k']}: {x['v']}" for x in d['items']])]
    if cid == 'kb_separation_anxiety':
        d = load('kb', 'separation_anxiety.json')
        return [sec('이런 신호가 보여요', d['signs']), sec('확인해 보기', [d.get('check')]),
                sec('해 주세요', d['do']), sec('하지 마세요', d['dont'])]
    if cid == 'kb_socialization':
        d = load('kb', 'socialization.json')
        return [sec('알아 두세요', d['key_facts']), sec('해 볼 활동', d['activities']),
                sec('3개월 이후', [d.get('after_3_months')])]
    if cid == 'kb_toxic_plants':
        d = load('kb', 'toxic_plants.json')
        return None  # plants 로 따로 만들어요
    if cid == 'kb_vaccination':
        d = load('kb', 'vaccination.json')
        p = d['puppy_schedule']
        return [sec('필수 백신', [x['disease'] for x in d['core_vaccines']]),
                sec('지역에 따라 필수', [f"{x['disease']}: {x['note']}" for x in d['regional_core']]),
                sec('퍼피 접종 일정', [p['interval_weeks'], p['final_dose'], p['booster'], p['single_dose_case']]),
                sec('성견', [d.get('adult'), d.get('non_core'), d.get('annual_check')])]
    raise ValueError(cid)


def plants():
    d = load('kb', 'toxic_plants.json')
    keep = ('name', 'en', 'toxin', 'symptoms', 'risk', 'note')
    return {'items': [{k: x[k] for k in keep if k in x} for x in d['items']],
            'unchecked': d.get('names_only_unchecked', []), 'note': d.get('note', '')}


def toxic_fields(text):
    """독성 음식 청크 본문(이름/성분/증상/메모 + 마지막 안내문)을 나눠요."""
    f, key = {'symptoms': [], 'aliases': []}, None
    lines = [l for l in text.split('\n') if l.strip()]
    for l in lines:
        m = re.match(r'^(\w+):\s*(.*)$', l)
        if m:
            key = m.group(1)
            if m.group(2):
                f[key] = m.group(2)
        elif l.startswith('- ') and key in ('symptoms', 'aliases'):
            f[key].append(l[2:])
    f['advice'] = lines[-1]
    return f


def build_chunks():
    chunks = []
    with open(os.path.join(SRC, 'kb', 'chatbot', 'chunks.jsonl'), encoding='utf-8') as fh:
        for line in fh:
            if not line.strip():
                continue
            c = json.loads(line)
            if c['type'] == 'toxic_food':
                c['toxic'] = toxic_fields(c['text'])
            elif c['type'] == 'reference':
                if c['id'] == 'kb_toxic_plants':
                    c['plants'] = plants()
                else:
                    c['sections'] = reference_sections(c['id'])
            chunks.append(c)
    return chunks


SIDO_SHORT = {'서울특별시': '서울', '부산광역시': '부산', '대구광역시': '대구', '인천광역시': '인천',
              '대전광역시': '대전', '울산광역시': '울산', '세종특별자치시': '세종', '경기도': '경기',
              '강원특별자치도': '강원', '충청북도': '충북', '충청남도': '충남', '전북특별자치도': '전북',
              '전남광주통합특별시': '전남광주', '경상북도': '경북', '경상남도': '경남', '제주특별자치도': '제주'}
# 지역번호 없이 저장된 전화번호에 붙여요. 지역번호가 하나로 정해지지 않는 곳은 그대로 둬요.
AREA = {'서울': '02', '부산': '051', '대구': '053', '인천': '032', '대전': '042', '울산': '052',
        '세종': '044', '경기': '031', '강원': '033', '충북': '043', '충남': '041', '전북': '063',
        '경북': '054', '경남': '055', '제주': '064'}


def build_hospitals():
    d = load('public', 'hospitals.json')
    groups = {}
    for h in d['items']:
        addr = h.get('address_road') or h.get('address_lot') or ''
        tok = addr.split()
        if not tok:
            continue
        sido = SIDO_SHORT.get(tok[0], tok[0])
        if sido == '세종':
            sigungu = '세종시'
        else:
            sigungu = tok[1] if len(tok) > 1 else ''
            if sigungu.endswith('시') and len(tok) > 2 and tok[2].endswith('구'):
                sigungu += ' ' + tok[2]
        phone = re.sub(r'\D', '', h.get('phone') or '')
        if phone and not phone.startswith('0') and len(phone) in (7, 8) and not re.match(r'1[5-9]\d{6}$', phone):
            phone = AREA.get(sido, '') + phone
        lat, lon = h.get('lat'), h.get('lon')
        if not (lat and lon and 32 < lat < 39.5 and 124 < lon < 132):
            lat = lon = None
        groups.setdefault(sido, []).append(
            [h['name'], addr, phone, lat, lon, 1 if h.get('is_24h_by_name') else 0, sigungu])
    shutil.rmtree(os.path.join(OUT, 'hospitals'), ignore_errors=True)
    index = {'source': d['source'], 'fetched': d['fetched'], 'regions': []}
    for n, sido in enumerate(SIDO_SHORT.values()):
        rows = groups.get(sido)
        if not rows:
            continue
        pts = [(r[3], r[4]) for r in rows if r[3]]
        file = f'hospitals/{n:02d}.json'
        dump(file, rows)
        index['regions'].append({
            'sido': sido, 'file': file, 'count': len(rows),
            'sigungu': sorted({r[6] for r in rows if r[6]}),
            'bbox': [min(p[0] for p in pts), min(p[1] for p in pts),
                     max(p[0] for p in pts), max(p[1] for p in pts)] if pts else None})
    unknown = set(groups) - set(SIDO_SHORT.values())
    assert not unknown, f'모르는 시도: {unknown}'
    dump('hospitals/index.json', index)
    return sum(len(v) for v in groups.values())


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    chunks = build_chunks()
    size = dump('chunks.json', chunks)
    n = build_hospitals()
    shutil.copyfile(os.path.join(SRC, 'kb', 'chatbot', 'SYSTEM_PROMPT.md'), os.path.join(OUT, 'SYSTEM_PROMPT.md'))
    print(f'chunks {len(chunks)} ({size // 1024} KB), hospitals {n}')
