(function () {
  'use strict';
  const S = window.PetSearch;
  const KEY = 'petorial-chat-v1';
  const URGENCY = { emergency: '지금 바로 병원', today: '오늘 안에 진료 권장', soon: '며칠 안에 진료 권장', watch: '집에서 지켜볼 수 있어요' };
  const EXAMPLES = ['우리 애가 초콜릿을 먹었어요', '노란 거 한 번 토했어요', '설사를 해요', '다리를 절어요', '혼자 두면 계속 울어요', '하루에 밥 몇 번 줘요?'];
  const DISCLAIMER = '진단이나 처방이 아닌 일반 정보예요. 아직 수의사 감수 전이에요. 이상이 있으면 동물병원에 연락하세요.';

  const $ = (id) => document.getElementById(id);
  const log = $('log'), input = $('q');
  let index = null, waiting = null;
  let history = [];

  function h(tag, attrs, ...kids) {
    const el = document.createElement(tag);
    for (const k in attrs || {}) {
      const v = attrs[k];
      if (k.startsWith('on')) el.addEventListener(k.slice(2), v);
      else if (v !== false && v != null) el.setAttribute(k, v === true ? '' : v);
    }
    for (const kid of kids.flat()) if (kid != null && kid !== false) el.append(kid);
    return el;
  }
  const store = {
    get() { try { return JSON.parse(sessionStorage.getItem(KEY)) || {}; } catch (e) { return {}; } },
    set(patch) { try { sessionStorage.setItem(KEY, JSON.stringify(Object.assign(store.get(), patch))); } catch (e) { /* 저장 못 해도 동작해요 */ } }
  };
  async function getJSON(url) {
    const r = await fetch(url);
    if (!r.ok) throw new Error(url + ' ' + r.status);
    return r.json();
  }

  /* ---------- 병원 찾기 (위치는 이 화면 안에서만 계산해요) ---------- */
  const hosp = { index: null, files: new Map(), pos: null, sido: '', sigungu: '', status: '', limit: 5 };
  const views = new Set();

  const hIndex = () => hosp.index || (hosp.index = getJSON('data/hospitals/index.json').catch((e) => { hosp.index = null; throw e; }));
  /* 24시 여부는 공공데이터에 없어요. 직접 전화해 본 결과를 이 기기에 적어 두고, 이름보다 먼저 믿어요. */
  const H24 = 'petorial.h24.v1';
  let checked = {};
  try { checked = JSON.parse(localStorage.getItem(H24)) || {}; } catch (e) { /* 저장이 막혀도 동작해요 */ }
  const hKey = (row) => row[0] + '|' + row[1];
  const applyChecked = (rows) => { for (const r of rows) { if (r[7] === undefined) r[7] = r[5]; const c = checked[hKey(r)]; r[5] = c ? c.v : r[7]; } return rows; };
  function setChecked(row, v) {
    if (v === null) delete checked[hKey(row)];
    else checked[hKey(row)] = { v, d: new Date().toLocaleDateString('ko-KR') };
    try { localStorage.setItem(H24, JSON.stringify(checked)); } catch (e) { /* 이번 화면에서만 적용돼요 */ }
    applyChecked([row]);
    for (const w of views) w.render();
  }
  function hFile(file) {
    if (!hosp.files.has(file)) hosp.files.set(file, getJSON('data/' + file).then(applyChecked).catch((e) => { hosp.files.delete(file); throw e; }));
    return hosp.files.get(file);
  }
  function km(a, b, c, d) {
    const r = Math.PI / 180;
    const x = Math.sin((c - a) * r / 2) ** 2 + Math.cos(a * r) * Math.cos(c * r) * Math.sin((d - b) * r / 2) ** 2;
    return 12742 * Math.asin(Math.sqrt(x));
  }
  /* 가까운 시도부터 읽어서, 더 가까울 수 없으면 멈춰요. */
  async function nearest(pos, urgent) {
    const idx = await hIndex();
    const regions = idx.regions.filter((r) => r.bbox).map((r) => {
      const [a, b, c, d] = r.bbox;
      return { r, min: km(pos.lat, pos.lon, Math.min(Math.max(pos.lat, a), c), Math.min(Math.max(pos.lon, b), d)) };
    }).sort((x, y) => x.min - y.min);
    let all = [];
    for (const { r, min } of regions) {
      const enough = all.length >= 5 && min > all[4].dist;
      const have24 = !urgent || all.filter((x) => x.row[5] && x.dist <= 30).length >= 2 || min > 30;
      if (enough && have24) break;
      const rows = await hFile(r.file);
      for (const row of rows) if (row[3] != null) all.push({ row, dist: km(pos.lat, pos.lon, row[3], row[4]) });
      all.sort((x, y) => x.dist - y.dist);
    }
    if (!urgent) return all.slice(0, 5);
    const first = all.filter((x) => x.row[5] && x.dist <= 30).slice(0, 2);
    return first.concat(all.filter((x) => !first.includes(x)).slice(0, 5 - first.length));
  }
  async function byRegion(urgent) {
    const idx = await hIndex();
    const reg = idx.regions.find((r) => r.sido === hosp.sido);
    if (!reg) return { list: [], total: 0 };
    let rows = (await hFile(reg.file)).filter((x) => !hosp.sigungu || x[6] === hosp.sigungu);
    rows = rows.slice().sort((a, b) => (urgent ? b[5] - a[5] : 0) || (b[2] ? 1 : 0) - (a[2] ? 1 : 0) || a[0].localeCompare(b[0], 'ko'));
    return { list: rows.slice(0, hosp.limit).map((row) => ({ row })), total: rows.length };
  }
  function fmtPhone(p) {
    const m = p.match(/^(02|0\d{2})(\d{3,4})(\d{4})$/);
    return m ? `${m[1]}-${m[2]}-${m[3]}` : p;
  }
  function hospitalItem({ row, dist }) {
    const [name, addr, phone, , , is24, sigungu] = row;
    return h('li', null,
      h('div', { class: 'hname' }, is24 ? h('span', { class: 'h24' }, checked[hKey(row)] ? '24시 확인함' : '24시(이름 기준)') : null, name),
      h('div', { class: 'hmeta' }, (dist != null ? `직선거리 ${dist < 1 ? Math.round(dist * 1000) + 'm' : dist.toFixed(1) + 'km'} · ` : '') + addr),
      h('div', { class: 'actions' },
        phone ? h('a', { class: 'solid', href: 'tel:' + phone }, '전화 ' + fmtPhone(phone)) : h('span', { class: 'hmeta' }, '전화번호 정보 없음'),
        row[3] != null ? h('a', { class: 'outline', href: `https://map.kakao.com/link/to/${encodeURIComponent(name.replace(/,/g, ' '))},${row[3]},${row[4]}`, target: '_blank', rel: 'noopener' }, '길찾기') : null,
        h('a', { class: 'outline', href: 'https://map.kakao.com/link/search/' + encodeURIComponent(name + ' ' + sigungu), target: '_blank', rel: 'noopener' }, '지도 보기')),
      checked[hKey(row)]
        ? h('p', { class: 'hmeta check24' }, `${checked[hKey(row)].d}에 ${checked[hKey(row)].v ? '24시로' : '24시가 아닌 곳으로'} 적어 뒀어요. `, h('button', { type: 'button', class: 'plain', onclick: () => setChecked(row, null) }, '지우기'))
        : h('p', { class: 'hmeta check24' }, '전화해 보니 24시인가요? ', h('button', { type: 'button', class: 'plain', onclick: () => setChecked(row, 1) }, '맞아요'), h('button', { type: 'button', class: 'plain', onclick: () => setChecked(row, 0) }, '아니에요')));
  }
  function locate() {
    if (!navigator.geolocation) { setHosp({ status: '이 브라우저는 위치를 지원하지 않아요. 지역을 골라 주세요.' }); return; }
    setHosp({ status: '위치를 확인하고 있어요… 위치는 이 기기에서만 계산해요.' });
    navigator.geolocation.getCurrentPosition(
      (p) => setHosp({ pos: { lat: p.coords.latitude, lon: p.coords.longitude }, status: '' }),
      (e) => setHosp({ status: e.code === 1
        ? '위치가 꺼져 있어요. 주소창 옆 자물쇠나 설정 단추를 눌러 위치를 허용하거나, 아래에서 지역을 골라 주세요.'
        : '위치를 가져오지 못했어요. 아래에서 지역을 골라 주세요.' }),
      { timeout: 10000, maximumAge: 300000 });
  }
  function setHosp(patch) {
    Object.assign(hosp, patch);
    store.set({ sido: hosp.sido, sigungu: hosp.sigungu });
    for (const v of views) v.render();
  }

  function hospitalWidget(urgent) {
    const sido = h('select', { 'aria-label': '시도' });
    const sigungu = h('select', { 'aria-label': '시군구' });
    const status = h('p', { class: 'status', role: 'status' });
    const list = h('ul', { class: 'hlist' });
    const more = h('button', { type: 'button', class: 'outline', hidden: true, onclick: () => setHosp({ limit: hosp.limit + 10 }) }, '더 보기');
    sido.addEventListener('change', () => setHosp({ sido: sido.value, sigungu: '', pos: null, limit: 5, status: '' }));
    sigungu.addEventListener('change', () => setHosp({ sigungu: sigungu.value, pos: null, limit: 5, status: '' }));
    const el = h('div', null,
      h('div', { class: 'pick' }, h('button', { type: 'button', class: 'solid', onclick: locate }, '내 위치로 찾기'), sido, sigungu),
      status, list, more);
    let seq = 0;
    const view = {
      el,
      async render() {
        const mine = ++seq;
        try {
          const idx = await hIndex();
          if (mine !== seq) return;
          sido.replaceChildren(h('option', { value: '' }, '시/도 선택'), ...idx.regions.map((r) => h('option', { value: r.sido }, r.sido)));
          sido.value = hosp.sido;
          const reg = idx.regions.find((r) => r.sido === hosp.sido);
          sigungu.replaceChildren(h('option', { value: '' }, '시/군/구 전체'), ...(reg ? reg.sigungu : []).map((s) => h('option', { value: s }, s)));
          sigungu.value = hosp.sigungu;
          let items = [], total = 0, text = '지역을 고르거나 내 위치로 찾아 주세요. 위치는 이 기기에서만 계산해요.';
          if (hosp.pos) {
            items = await nearest(hosp.pos, urgent);
            text = urgent ? '30km 안의 24시 병원을 먼저, 그다음 가까운 순서예요.' : '내 위치에서 가까운 순서예요.';
          } else if (hosp.sido) {
            ({ list: items, total } = await byRegion(urgent));
            text = `${hosp.sido} ${hosp.sigungu} ${total}곳`;
          }
          if (mine !== seq) return;
          if (items.length) text += ' 진료 중인지 전화로 먼저 확인해 주세요. 24시 표시는 병원 이름이나 직접 적어 둔 기록 기준이에요.';
          status.textContent = hosp.status || text;
          list.replaceChildren(...items.map(hospitalItem));
          more.hidden = !(!hosp.pos && total > items.length);
        } catch (e) {
          status.textContent = '병원 목록을 불러오지 못했어요. 인터넷 연결을 확인해 주세요.';
        }
      }
    };
    views.add(view);
    view.render();
    return view;
  }

  function openFinder() {
    $('finder').classList.add('open');
    const reg = $('finder-body').querySelector('select');
    if (reg && window.innerWidth >= 980) reg.focus();
  }

  /* ---------- 급할 때 병원 찾기 팝업 ---------- */
  const POP = {
    emergency: ['지금 바로 동물병원에 가세요', '출발하기 전에 전화해서 증상을 알려 주세요. 이동하면서 할 일은 팝업을 닫으면 답변에 있어요.', '답변 보기'],
    today: ['오늘 안에 진료를 받아 보세요', '가까운 병원에 전화해서 오늘 진료가 되는지 먼저 물어보세요.', '답변 먼저 보기'],
  };
  /* 답이 급한 정도. 정보만 묻는 질문이면 null */
  const popLevel = (res) => res.emergency ? 'emergency' : res.top && res.top.urgency === 'today' && !res.infoOnly && !res.askFood && res.note !== 'unknown_eaten' ? 'today' : null;
  let popView = null;
  function openPop(level) {
    const d = $('urgent'), [title, text, close] = POP[level];
    if (popView) views.delete(popView);
    popView = hospitalWidget(level === 'emergency');
    d.className = 'urgent ' + level;
    d.replaceChildren(h('h2', { id: 'urgent-title', tabindex: '-1' }, title), h('p', null, text), popView.el,
      h('button', { type: 'button', class: 'ghost wide', onclick: () => d.close() }, close));
    if (!d.open) d.showModal();
    $('urgent-title').focus();
    if (!hosp.pos) locate();
  }

  /* ---------- 답변 카드 ---------- */
  const list = (items) => h('ul', null, items.map((t) => h('li', null, t)));
  const block = (title, items) => (items && items.length ? [h('h4', null, title), list(items)] : []);

  function careBody(text) {
    const body = text.split('\n').filter((l) => l.trim() && !l.startsWith('# ') && !l.startsWith('응급도:'));
    return list(body.map((l) => l.replace(/^-\s*/, '')));
  }

  function cardBody(c, res) {
    const out = [];
    if (c.type === 'symptom' || c.type === 'behavior') {
      const paras = c.text.split('\n\n').map((p) => p.trim()).filter((p) => p && !p.startsWith('#') && !p.startsWith('응급도:'));
      const intro = paras[0] && !/^(가능한 원인|지금 할 일|하지 말 것|이럴 땐)/.test(paras[0]) ? h('p', { class: 'lead' }, paras[0]) : null;
      const vet = c.see_vet_if && c.see_vet_if.length ? h('div', { class: 'vet' }, block('이럴 땐 병원에 가요', c.see_vet_if)) : null;
      const home = [intro, ...block(c.id === 'sym_poison' ? '예를 들면 이런 것이 위험해요' : '이럴 수 있어요', c.causes), ...block('지금 할 일', c.do)];
      const dont = block('하지 말 것', c.dont);
      /* 응급 표현이 있는데 카드가 '지켜보기'용이면, 병원 기준을 먼저 보여 주고 나머지는 접어요. */
      if (res.emergency && c.urgency !== 'emergency') out.push(vet, ...dont, h('details', null, h('summary', null, '평소 돌봄 정보 보기'), home));
      else out.push(...home, ...dont, vet);
    } else if (c.type === 'toxic_food') {
      const t = c.toxic;
      const now = h('div', { class: 'vet' }, block(res.askFood ? '먹었다면 이렇게 해요' : '지금 할 일', [t.advice]));
      const why = [...block('왜 위험해요', [t.cause, t.note].filter(Boolean)), ...block('나타날 수 있는 증상', t.symptoms)];
      out.push(...(res.askFood ? [...why, now] : [now, ...why]));
    } else if (c.plants) {
      const p = c.plants;
      const items = p.items.filter((x) => !res.plant || x.name === res.plant);
      for (const x of items) out.push(h('h4', null, x.name + (x.risk === 'high' ? ' (위험 높음)' : '')),
        list([x.toxin && '성분: ' + x.toxin, x.symptoms && '증상: ' + x.symptoms.join(', '), x.note].filter(Boolean)));
      if (!res.plant) out.push(...block('아직 확인하지 못한 식물 (안전하다는 뜻이 아니에요)', [p.unchecked.join(', ')]), h('p', { class: 'lead' }, p.note));
    } else if (c.sections) {
      for (const s of c.sections) out.push(...block(s.h, s.items));
    } else {
      out.push(careBody(c.text));
    }
    return out;
  }

  function sources(c) {
    return h('div', { class: 'src' }, h('h4', null, '참고한 출처'),
      h('ul', null, (c.sources || []).map((s) => h('li', null,
        /^https?:\/\//.test(s.url || '') ? h('a', { href: s.url, target: '_blank', rel: 'noopener' }, s.title) : s.title))));
  }

  function answerCard(res) {
    const c = res.top;
    let badge = null;
    if (c.type === 'toxic_food' && res.askFood) badge = h('span', { class: 'badge today' }, '먹이면 안 돼요');
    else if (res.emergency) badge = h('span', { class: 'badge emergency' }, URGENCY.emergency);
    else if (c.urgency && !res.infoOnly && res.note !== 'unknown_eaten') badge = h('span', { class: 'badge ' + c.urgency }, URGENCY[c.urgency]);
    else badge = h('span', { class: 'badge' }, '알아 두면 좋아요');
    const notes = [];
    if (res.askFood && c.type === 'toxic_food') notes.push('이미 먹었다면 먹은 양과 시간을 확인하고 동물병원에 연락하세요.');
    if (res.note === 'unknown_eaten') notes.push('무엇이 위험한지 자료에서 바로 확인하지 못했어요. 안전하다는 뜻이 아니에요. 먹은 것과 양을 적어 병원에 전화해 물어보세요.');
    return h('article', { class: 'card' },
      badge,
      h('h3', null, c.title),
      notes.map((n) => h('p', { class: 'note' }, n)),
      cardBody(c, res),
      h('div', { class: 'actions' }, h('button', { type: 'button', class: 'outline', onclick: openFinder }, '가까운 동물병원 보기')),
      sources(c),
      h('p', { class: 'disclaimer' }, DISCLAIMER));
  }

  function banner(res) {
    return h('section', { class: 'banner', role: 'alert' },
      h('h3', null, '지금 바로 동물병원에 가세요'),
      h('p', null, '출발하기 전에 전화해서 증상을 알려 주세요. 밤이나 휴일에는 24시 병원을 먼저 확인하세요.'),
      h('div', { class: 'actions' }, h('button', { type: 'button', class: 'solid red', onclick: () => openPop('emergency') }, '가까운 병원 찾기')));
  }

  function relatedChips(chunks) {
    if (!chunks.length) return null;
    return h('div', { class: 'related' }, h('p', null, '함께 확인해 보세요'),
      h('div', { class: 'chips' }, chunks.map((c) => h('button', { type: 'button', class: 'chip', onclick: () => ask(c.title, c.id) }, c.title.replace('먹으면 위험한 음식: ', '')))));
  }

  const exampleChips = (items) => h('div', { class: 'chips' }, items.map((t) => h('button', { type: 'button', class: 'chip', onclick: () => ask(t) }, t)));

  function resolve(entry) {
    if (entry.id && index.byId.has(entry.id)) {
      const top = index.byId.get(entry.id);
      return { top, related: [], emergency: top.urgency === 'emergency', infoOnly: false, askFood: false, note: null, plant: null };
    }
    return S.search(index, entry.q);
  }

  function renderTurn(entry) {
    const res = resolve(entry);
    const turn = h('div', { class: 'turn' }, h('div', { class: 'me' }, entry.q));
    if (res.emergency) turn.append(banner(res));
    if (res.top) {
      const card = answerCard(res);
      turn.append(card);
      const rel = relatedChips(res.related);
      if (rel) turn.append(rel);
      /* LLM 은 꺼져 있어서 지금은 항상 null 이에요. */
      window.PetLLM.generateAnswer(entry.q, [res.top, ...res.related]).then((text) => {
        if (text) card.before(h('article', { class: 'card' }, h('p', null, text)));
      }).catch(() => {});
    } else {
      turn.append(h('article', { class: 'card' },
        h('h3', null, res.note === 'unknown_food' ? '이 음식은 자료에 없어요' : '딱 맞는 자료를 찾지 못했어요'),
        h('p', { class: 'lead' }, res.note === 'unknown_food'
          ? '위험 음식 목록에 없다고 안전한 것은 아니에요. 먹이기 전에 수의사에게 물어봐 주세요.'
          : '어디가, 언제부터, 어떻게 그런지 조금 더 적어 주세요. 평소와 많이 다르면 수의사에게 연락하세요.'),
        h('div', { class: 'actions' }, h('button', { type: 'button', class: 'outline', onclick: openFinder }, '가까운 동물병원 보기')),
        h('h4', null, '이렇게 물어보세요'),
        exampleChips(EXAMPLES.slice(0, 4))));
    }
    log.append(turn);
    turn.level = popLevel(res);
    return turn;
  }

  function ask(q, id) {
    q = String(q).trim();
    if (!q) return;
    if (!index) { waiting = [q, id]; return; }      // 자료를 읽는 중이면 다 읽은 뒤에 답해요
    $('finder').classList.remove('open');
    const entry = id ? { q, id } : { q };
    history = history.concat(entry).slice(-20);
    store.set({ history });
    $('empty').hidden = true;
    $('reset').hidden = false;
    const turn = renderTurn(entry);
    log.scrollTop += turn.getBoundingClientRect().top - log.getBoundingClientRect().top - 8;
    if (turn.level) openPop(turn.level);
  }

  async function init() {
    const saved = store.get();
    hosp.sido = saved.sido || '';
    hosp.sigungu = saved.sigungu || '';
    $('examples').replaceWith(Object.assign(exampleChips(EXAMPLES), { id: 'examples' }));
    $('open-finder').addEventListener('click', openFinder);
    $('urgent').addEventListener('click', (e) => { if (e.target === $('urgent')) $('urgent').close(); });
    $('close-finder').addEventListener('click', () => $('finder').classList.remove('open'));
    $('reset').addEventListener('click', () => {
      history = [];
      store.set({ history });
      for (const t of log.querySelectorAll('.turn')) t.remove();
      for (const v of views) if (!v.el.isConnected) views.delete(v);
      $('empty').hidden = false;
      $('reset').hidden = true;
    });
    $('form').addEventListener('submit', (e) => {
      e.preventDefault();
      ask(input.value);
      if (index) input.value = '';
    });
    $('finder-body').append(hospitalWidget(false).el);
    try {
      index = S.buildIndex(await getJSON('data/chunks.json'));
    } catch (e) {
      log.append(h('p', { class: 'note', role: 'alert' }, '자료를 불러오지 못했어요. 새로고침해 주세요.'));
      return;
    }
    history = saved.history || [];
    if (history.length) {
      $('empty').hidden = true;
      $('reset').hidden = false;
      history.forEach(renderTurn);
      log.scrollTop = log.scrollHeight;
    }
    if (waiting) { ask(...waiting); input.value = ''; }
    document.body.dataset.ready = '1';
  }
  init();
})();
