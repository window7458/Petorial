'use strict';
const KEY = 'petorial.app.v1';
const $view = document.getElementById('view');
const esc = s => String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const src = (title, url) => `<span class="src">[<a href="${esc(url)}" target="_blank" rel="noopener">출처: ${esc(title)}</a>]</span>`;

// ---------------- 저장 ----------------
const blank = () => ({ answers: {}, q: 0, breed: null, checks: {}, sido: '', sigungu: '' });
let state = blank();
try { state = { ...state, ...JSON.parse(localStorage.getItem(KEY) || '{}') }; } catch { /* 저장이 막혀도 그대로 써요 */ }
const save = () => { try { localStorage.setItem(KEY, JSON.stringify(state)); } catch { /* 무시 */ } };

// ---------------- 질문 ----------------
const QUESTIONS = [
  { id: 'home', q: '어떤 집에서 살아요?', options: [['studio', '원룸·오피스텔'], ['apt', '아파트·빌라'], ['yard', '마당 있는 집']] },
  { id: 'walk', q: '하루에 산책할 수 있는 시간은요?', options: [[0.4, '30분 이하'], [0.6, '30분~1시간'], [0.8, '1~2시간'], [1.0, '2시간 넘게']] },
  { id: 'alone', q: '강아지가 혼자 있는 시간은 하루에 얼마나 돼요?', options: [['short', '2시간 이하'], ['mid', '2~4시간'], ['long', '4~8시간'], ['vlong', '8시간 넘게']] },
  { id: 'shed', q: '털 빠짐은 어느 정도 괜찮아요?', options: [['any', '많이 빠져도 괜찮아요'], ['some', '털갈이 정도는 괜찮아요'], ['none', '거의 안 빠지면 좋겠어요']] },
  { id: 'groom', q: '털 관리에 얼마나 시간을 쓸 수 있어요?', options: [['high', '매일 빗질하고 미용실도 다닐 수 있어요'], ['mid', '일주일에 몇 번 빗질할 수 있어요'], ['low', '손이 적게 가면 좋겠어요']] },
  { id: 'noise', q: '짖는 소리에 얼마나 민감한 환경이에요?', options: [['high', '이웃이 가까워 조용해야 해요'], ['mid', '보통이에요'], ['low', '크게 신경 쓰지 않아도 돼요']] },
  { id: 'first', q: '반려견을 키워 본 적이 있어요?', options: [['yes', '이번이 처음이에요'], ['no', '키워 본 적 있어요']] },
  { id: 'family', q: '함께 사는 가족 중에 해당하는 게 있어요?', options: [['none', '해당 없어요'], ['kid', '아이가 있어요'], ['pet', '다른 동물이 있어요'], ['both', '아이와 다른 동물이 있어요']] },
];
const done = () => QUESTIONS.every(q => q.options.some(([v]) => v === state.answers[q.id]));

// ---------------- 점수 (100점에서 안 맞는 만큼 빼요) ----------------
const ENERGY = { 0.2: '거의 누워 지내는 편', 0.4: '차분한 편', 0.6: '보통', 0.8: '많은 편', 1: '아주 많은 편' };
const SHED = { 0.2: '적게 빠짐', 0.4: '가끔 빠짐', 0.6: '털갈이 철에 빠짐', 0.8: '자주 빠짐', 1: '아주 많이 빠짐' };
const GROOM = { 0.2: '가끔 목욕·빗질', 0.4: '주 1회 빗질', 0.6: '주 2~3회 빗질', 0.8: '매일 빗질', 1: '전문 미용 필요' };
const TRAIN = { 0.2: '고집이 있는 편', 0.4: '독립적인 편', 0.6: '무난한 편', 0.8: '배우기 쉬운 편', 1: '잘 따르는 편' };
const DEMEANOR = { 0.2: '낯가림이 큼', 0.4: '낯선 사람을 조심함', 0.6: '주변에 잘 반응함', 0.8: '친근한 편', 1: '사교적인 편' };
const WALK_TEXT = { 0.4: '30분 이하', 0.6: '30분~1시간', 0.8: '1~2시간', 1: '2시간 넘게' };

function score(b, a) {
  if (b.e == null) return null; // 활동량 자료가 없으면 점수를 매기지 않아요
  let n = 100; const ok = [], no = [];
  const cut = (v, text) => { if (v > 0) { n -= v; no.push([v, text]); } };
  const gap = b.e - a.walk;
  if (gap > 0.01) cut(gap * 90, `활동량이 ${ENERGY[b.e]}이라, 산책 ${WALK_TEXT[a.walk]}으로는 부족할 수 있어요.`);
  else if (gap < -0.35) cut((-gap - 0.35) * 25, `활동량이 ${ENERGY[b.e]}이라 긴 산책은 힘들어할 수 있어요.`);
  else ok.push(`활동량이 ${ENERGY[b.e]}이라 산책 시간과 맞아요.`);

  if (b.s == null) cut(a.shed === 'any' ? 0 : 12, '털 빠짐 자료가 없어요. 따로 확인해 주세요.');
  else if (a.shed !== 'any') {
    const over = b.s - (a.shed === 'none' ? 0.2 : 0.6);
    if (over > 0.01) cut(over * (a.shed === 'none' ? 70 : 60), `털 빠짐이 원하는 것보다 많을 수 있어요: ${SHED[b.s]}.`);
    else ok.push(`털 빠짐: ${SHED[b.s]}`);
  }
  if (b.g == null) cut(a.groom === 'high' ? 0 : 8, '털 관리 자료가 없어요.');
  else {
    const over = b.g - ({ low: 0.4, mid: 0.6, high: 1 })[a.groom];
    if (over > 0.01) cut(over * (a.groom === 'low' ? 60 : 45), `털 관리가 필요해요: ${GROOM[b.g]}.`);
    else ok.push(`털 관리: ${GROOM[b.g]}`);
  }
  const kg = b.w ? b.w[1] : null;
  if (kg != null && a.home !== 'yard') {
    const big = a.home === 'studio' ? (kg > 20 ? 22 : kg > 10 ? 10 : 0) : (kg > 25 ? 10 : 0);
    if (big) cut(big, `몸무게가 최대 ${Math.round(kg)}kg 정도라 지금 집에는 클 수 있어요.`);
    else ok.push(`몸무게 최대 ${Math.round(kg)}kg 정도예요.`);
  }
  if (a.first === 'yes') {
    if (b.t == null) cut(8, '훈련 성향 자료가 없어요.');
    else if (b.t < 0.6) cut((0.6 - b.t) * 50, `훈련할 때 ${TRAIN[b.t]}이라 처음이면 어려울 수 있어요.`);
    else ok.push(`훈련: ${TRAIN[b.t]}`);
  }
  if (a.family !== 'none' && b.d != null && b.d <= 0.4) cut(8, `${DEMEANOR[b.d]} 성향이라 가족·동물과 천천히 적응해야 해요.`);
  no.sort((x, y) => y[0] - x[0]);
  return { n: Math.max(0, Math.round(n)), ok, no: no.map(x => x[1]) };
}
const fitTag = r => r.n >= 85 ? '<span class="tag">잘 맞아요</span>' : r.n >= 65 ? '<span class="tag">대체로 맞아요</span>' : '<span class="tag warn">따져볼 점이 있어요</span>';

let DB; // {breeds, care, shelters}
const nameOf = b => b.ko || b.en;
const keyOf = b => b.id || b.en;
const findBreed = k => k === 'mix' ? { id: 'mix', en: 'Mixed', ko: '믹스견' } : DB.breeds.breeds.find(b => keyOf(b) === k);
const rank = list => list.map(b => ({ b, r: score(b, state.answers) }))
  .sort((x, y) => (y.r?.n ?? -1) - (x.r?.n ?? -1) || (x.b.rank ?? 999) - (y.b.rank ?? 999));
const try3d = b => b.id ? `<a class="btn" href="../3d/index.html?breed=${encodeURIComponent(b.id)}">3D로 같이 살아보기</a>` : '';
const pic = (b, size) => b.id ? `<img src="img/${esc(b.id)}.webp" alt="${esc(nameOf(b))} 3D 모습" width="${size}" height="${size}">` : '';
const dangerNote = b => b.danger ? `<div class="note"><b>맹견으로 정해진 견종이에요.</b> 허가, 책임보험, 교육, 입마개 같은 의무가 있어요. ${lawSrc()}</div>` : '';
const lawSrc = () => src('찾기쉬운 생활법령', DB.care.korea_law.sources[0].url);
const breedSrc = () => DB.breeds.source.map(s => src(s.title, s.url)).join(' ');

// ---------------- 화면 ----------------
function home() {
  const saved = state.breed && findBreed(state.breed);
  const n = Object.keys(state.answers).length;
  $view.innerHTML = `
  <section class="hero">
    <div>
      <h1>입양하기 전에,<br>먼저 같이 살아봐요</h1>
      <p>생활에 맞는 견종을 찾고, 3D로 돌봄을 해 보고, 현실 준비까지 확인해요.</p>
      <div class="row">
        <a class="btn" href="${done() ? '#result' : '#quiz'}">${done() ? '내 결과 보기' : n ? '이어서 답하기' : '나와 맞는 견종 찾기'}</a>
        <a class="btn line" href="../3d/index.html">3D 바로 체험하기</a>
      </div>
    </div>
    <div class="dogs"><img src="img/corgi.webp" alt=""><img src="img/pomeranian.webp" alt=""><img src="img/beagle.webp" alt=""></div>
  </section>
  ${saved ? `<div class="note mint">지금 준비 중인 견종: <b>${esc(nameOf(saved))}</b> · <a href="#prep">이어서 준비하기</a></div>` : ''}
  <h2>이렇게 진행해요</h2>
  <div class="grid g3">
    <a class="card step" href="#quiz"><b>1</b><h3>견종 찾기</h3><p class="muted small">질문 ${QUESTIONS.length}개에 답하면 맞는 견종과 이유를 알려드려요.</p></a>
    <a class="card step" href="#prep"><b>2</b><h3>실전 준비</h3><p class="muted small">법적 의무, 준비물, 접종, 사회화를 확인해요.</p></a>
    <a class="card step" href="#shelter"><b>3</b><h3>입양처 찾기</h3><p class="muted small">우리 동네 동물보호센터를 찾아요.</p></a>
  </div>
  <div class="row"><a class="btn line" href="#cost">양육비 기록하기</a><a class="btn line" href="../chat/">궁금한 점 상담 챗봇에게 묻기</a></div>`;
}

function quiz() {
  const i = Math.min(Math.max(state.q | 0, 0), QUESTIONS.length - 1), q = QUESTIONS[i];
  $view.innerHTML = `<section class="quiz">
    <p class="muted small">${i + 1} / ${QUESTIONS.length}</p>
    <div class="bar"><i style="width:${(i + 1) / QUESTIONS.length * 100}%"></i></div>
    <h1>${esc(q.q)}</h1>
    <div class="opts">${q.options.map(([v, t], k) => `<button type="button" class="opt" data-k="${k}" aria-pressed="${state.answers[q.id] === v}">${esc(t)}</button>`).join('')}</div>
    <div class="row">
      <button type="button" class="btn line" id="prev" ${i ? '' : 'disabled'}>이전</button>
      ${state.answers[q.id] !== undefined ? `<button type="button" class="btn" id="next">${i === QUESTIONS.length - 1 ? '결과 보기' : '다음'}</button>` : ''}
    </div>
  </section>`;
  const next = () => {
    if (i < QUESTIONS.length - 1) { state.q = i + 1; save(); render(); return; }
    const first = QUESTIONS.findIndex(x => state.answers[x.id] === undefined);
    if (first >= 0) { state.q = first; save(); render(); } else { save(); location.hash = 'result'; }
  };
  $view.querySelectorAll('.opt').forEach(el => el.onclick = () => { state.answers[q.id] = q.options[el.dataset.k][0]; next(); });
  $view.querySelector('#prev').onclick = () => { state.q = i - 1; save(); render(); };
  const nx = $view.querySelector('#next'); if (nx) nx.onclick = next;
}

function lifeNotes() {
  const a = state.answers, out = [], sep = DB.care.separation_anxiety;
  if (a.alone === 'long' || a.alone === 'vlong') out.push(`<div class="note"><b>혼자 있는 시간이 길어요.</b> 성견도 혼자 두는 시간은 최대 4시간 정도가 권장돼요. 가족 분담, 펫시터, 유치원을 먼저 계획해 주세요. ${src('Dogs Trust', sep.sources[0].url)}</div>`);
  if (a.noise === 'high') out.push(`<div class="note brand"><b>짖음은 점수에 넣지 않았어요.</b> 견종별 짖음 수치 자료가 없고 개마다 달라요. 입양 전에 꼭 직접 만나 확인해 주세요. 혼자 있을 때의 짖음·하울링은 분리불안 신호일 수 있어요. ${src('Dogs Trust', sep.sources[0].url)}</div>`);
  if (a.family && a.family !== 'none') out.push(`<div class="note brand">아이·다른 동물과 잘 지내는지는 견종 수치 자료가 없어요. 개의 성격을 직접 확인하고 천천히 만나게 해 주세요.</div>`);
  return out.join('');
}

function result() {
  if (!done()) { location.replace('#quiz'); return; }
  const top = rank(DB.breeds.breeds.filter(b => b.id)).filter(x => x.r).slice(0, 3);
  $view.innerHTML = `
  <h1>이런 견종이 잘 맞아요</h1>
  <p class="muted">3D로 만날 수 있는 견종 중에서 골랐어요. 같은 견종이라도 성격은 개마다 달라요.</p>
  ${lifeNotes()}
  <div class="grid g3" style="margin-top:14px">${top.map(({ b, r }, i) => `
    <article class="card result">
      <div class="pic">${pic(b, 220)}</div>
      <h3>${i + 1}. ${esc(nameOf(b))} ${fitTag(r)}</h3>
      <ul class="why">${r.no.slice(0, 3).map(t => `<li class="no">${esc(t)}</li>`).join('')}${r.ok.slice(0, 4 - Math.min(r.no.length, 2)).map(t => `<li class="ok">${esc(t)}</li>`).join('')}</ul>
      <div class="row">${try3d(b)}<button type="button" class="btn line" data-prep="${esc(keyOf(b))}">이 견종 준비하기</button></div>
    </article>`).join('')}</div>
  <p class="small muted" style="margin-top:12px">견종 수치 ${breedSrc()}</p>
  <details><summary>점수는 어떻게 매겼어요?</summary>
    <p>산책 시간과 활동량, 털 빠짐, 털 관리, 집과 몸무게, 첫 반려견 여부와 훈련 성향, 가족 구성과 낯가림을 비교해요. 안 맞는 만큼 점수를 빼요. 비교 기준은 펫토리얼이 정한 참고용이고, 수의학적 판단이 아니에요.</p>
    <p>혼자 있는 시간과 짖음은 견종별 자료가 없어서 점수에 넣지 않고 안내만 해요.</p></details>
  <div class="card" style="margin-top:14px"><h3>믹스견도 좋은 가족이에요</h3><p class="small muted">믹스견은 개마다 크기와 성격이 달라서 점수를 매기지 않아요.</p>
    <div class="row">${try3d({ id: 'mix' })}<button type="button" class="btn line" data-prep="mix">믹스견 준비하기</button></div></div>
  <div class="row"><a class="btn line" href="#all">다른 견종도 보기</a><button type="button" class="btn line" id="again">다시 답하기</button></div>`;
  wirePrep();
  $view.querySelector('#again').onclick = () => { state.answers = {}; state.q = 0; save(); location.hash = 'quiz'; };
}

function wirePrep(root = $view) {
  root.querySelectorAll('[data-prep]').forEach(el => el.onclick = () => { state.breed = el.dataset.prep; save(); location.hash = 'prep'; });
}

let search = '', shown = 30;
function all() {
  const scored = done();
  const list = DB.breeds.breeds;
  const rows = scored ? rank(list) : [...list].sort((a, b) => nameOf(a).localeCompare(nameOf(b), 'ko')).map(b => ({ b, r: null }));
  $view.innerHTML = `
  <h1>전체 견종 ${list.length}종</h1>
  <p class="muted">${scored ? '내 답과 잘 맞는 순서예요. 자료가 없는 견종은 아래에 있어요.' : '<a href="#quiz">질문에 답하면</a> 맞는 순서로 보여드려요.'}</p>
  <input type="search" id="search" placeholder="견종 이름 검색 (한글·영어)" aria-label="견종 검색" value="${esc(search)}">
  <p class="small muted" id="count" role="status" style="margin-top:8px"></p>
  <ul class="list" id="rows"></ul>
  <div class="row"><button type="button" class="btn line" id="more">더 보기</button>${scored ? '<a class="btn line" href="#result">추천 결과로</a>' : ''}</div>
  <p class="small muted" style="margin-top:12px">견종 수치 ${breedSrc()}</p>`;
  const draw = () => {
    const q = search.trim().toLowerCase().replace(/\s/g, '');
    const hit = rows.filter(({ b }) => !q || ((b.ko || '') + b.en).toLowerCase().replace(/\s/g, '').includes(q));
    $view.querySelector('#count').textContent = `${hit.length}종`;
    $view.querySelector('#rows').innerHTML = hit.slice(0, shown).map(({ b, r }) => {
      const facts = [b.e != null && `활동량 ${ENERGY[b.e]}`, b.s != null && SHED[b.s], b.w && `${b.w[0]}~${b.w[1]}kg`].filter(Boolean).join(' · ');
      return `<li><div class="breedrow">${pic(b, 56)}<div><b>${esc(nameOf(b))}</b> ${r ? fitTag(r) : ''} ${b.danger ? '<span class="tag warn">맹견</span>' : ''}
        <div class="small muted">${esc(facts || '특성 자료가 아직 없어요')}</div>${r && r.no[0] ? `<div class="small">${esc(r.no[0])}</div>` : ''}</div>
        <button type="button" class="btn line" data-prep="${esc(keyOf(b))}">준비하기</button>${b.id ? `<a class="btn" href="../3d/index.html?breed=${b.id}">3D</a>` : ''}</div></li>`;
    }).join('') || '<li>찾는 견종이 없어요.</li>';
    $view.querySelector('#more').hidden = hit.length <= shown;
    wirePrep($view.querySelector('#rows'));
  };
  $view.querySelector('#search').oninput = e => { search = e.target.value; shown = 30; draw(); };
  $view.querySelector('#more').onclick = () => { shown += 30; draw(); };
  draw();
}

// data/kb/chatbot/chunks.jsonl 의 care_first_days 를 해요체로 옮긴 것
const FIRST_DAYS = ['새 환경이 낯설어 숨거나, 밥을 덜 먹거나, 밤에 낑낑거릴 수 있어요.', '조용한 공간에 켄넬과 물, 배변 패드를 두고 스스로 둘러보게 해요.',
  '손님 초대와 장거리 외출은 미뤄요.', '첫 주 안에 동물병원에서 기본 검진을 받아요.'];

function prep() {
  const b = state.breed && findBreed(state.breed);
  if (!b) {
    $view.innerHTML = `<h1>어떤 견종을 준비할까요?</h1><p class="muted">견종을 고르면 준비할 것을 모아 드려요.</p>
      <div class="row"><a class="btn" href="${done() ? '#result' : '#quiz'}">${done() ? '추천 결과에서 고르기' : '맞는 견종 찾기'}</a><a class="btn line" href="#all">전체 견종에서 고르기</a></div>`;
    return;
  }
  const c = DB.care, law = c.korea_law, vac = c.vaccination, soc = c.socialization, sep = c.separation_anxiety, tox = c.toxic_foods, heat = c.heat_safety;
  const S = (title, s) => src(title, s.url);
  const sLaw = lawSrc(), sSoc = S('AVSAB', soc.sources[0]), sSep = S('Dogs Trust', sep.sources[0]), sVac = S('WSAVA 2024', vac.sources[0]);
  const feed = c.chunks.care_puppy_feed, first = c.chunks.care_first_days, crate = c.chunks.care_crate;
  const sFeed = S('Merck Vet Manual', feed.sources[0]), sCrate = S('PDSA', crate.sources[0]), sFirst = S('Dogs Trust', first.sources[0]);

  const facts = [['몸무게', b.w && `${b.w[0]}~${b.w[1]}kg`], ['수명', b.life && `${b.life[0]}~${b.life[1]}년`], ['활동량', ENERGY[b.e]],
    ['털 빠짐', SHED[b.s]], ['털 관리', GROOM[b.g]], ['훈련', TRAIN[b.t]]].filter(f => f[1]);
  const r = done() && score(b, state.answers);
  const flat = ['French Bulldog', 'Shih Tzu', 'Pug', 'Boxer'].includes(b.en);

  const checklist = [
    ...law.duties.filter(d => d.id !== 'dangerous' || b.danger).map(d => [d.id, d.title, d.text, `${esc(d.penalty)} ${d.needs_check ? '<span class="tag warn">최신 법령 확인 필요</span>' : ''} ${sLaw}`]),
    ['family', '함께 돌볼 사람 정하기', '성견도 혼자 두는 시간은 최대 4시간 정도가 권장돼요.', sSep],
    ['vet', '다닐 동물병원 정하기', '접종 일정은 다니는 병원 기준으로 정해요.', sVac],
  ];
  const supplies = [
    ['leash', '목줄·가슴줄 (2m 이내)', '외출할 때 꼭 필요해요.', sLaw],
    ['nametag', '인식표', '보호자 연락처와 등록번호를 적어요.', sLaw],
    ['bag', '배변봉투', '배설물은 바로 치워요.', sLaw],
    ['kennel', '켄넬(하우스)', '벌주는 곳이 아니라 편히 쉬는 곳으로 만들어요.', sCrate],
    ['toys', '장난감·씹을 거리', '혼자 노는 연습에 도움이 돼요.', sSep],
    ['water', '물그릇과 편한 자리', '혼자 있을 때도 쓸 수 있게 준비해요.', sSep],
    ['food', '사료', '사료를 바꿀 때는 7~10일에 걸쳐 조금씩 바꿔요.', sFeed],
    ['pad', '배변 패드', '조용한 공간에 켄넬, 물과 함께 둬요.', sFirst],
  ];
  const checkList = (items, group) => `<ul class="list">${items.map(([id, title, text, extra]) => {
    const k = `${group}.${id}`;
    return `<li><label class="check"><input type="checkbox" data-check="${k}" ${state.checks[k] ? 'checked' : ''}><span><b>${esc(title)}</b><div class="small">${esc(text)}</div></span></label><div class="small muted" style="margin-left:34px">${extra}</div></li>`;
  }).join('')}</ul>`;
  const risk = { high: ['위험 높음', 'warn'], medium: ['주의', 'warn'], low: ['조금 주의', ''] };

  $view.innerHTML = `
  <div class="head">${pic(b, 110)}<div><h1>${esc(nameOf(b))} 맞이 준비</h1><a class="small" href="${done() ? '#result' : '#all'}">다른 견종 고르기</a></div></div>
  ${facts.length ? `<div class="facts">${facts.map(([k, v]) => `<div><small>${k}</small><b>${esc(v)}</b></div>`).join('')}</div><p class="small muted">견종 수치 ${breedSrc()}</p>` : '<div class="note brand">이 견종(또는 믹스견)은 특성 수치가 없어요. 개의 나이, 크기, 성격을 직접 확인해 주세요.</div>'}
  <div class="row">${try3d(b)}<a class="btn line" href="../chat/">상담 챗봇에게 묻기</a></div>
  ${dangerNote(b)}
  ${r && r.no.length ? `<h2>내 생활에서 미리 볼 점</h2><div class="card"><ul class="why">${r.no.map(t => `<li class="no">${esc(t)}</li>`).join('')}</ul></div>` : ''}
  ${done() ? lifeNotes() : ''}
  ${flat ? `<div class="note"><b>더위에 특히 조심해야 해요.</b> 코가 짧은 견종은 열사병 위험이 높아요. 더운 날은 이른 아침이나 저녁에 산책해요. ${S('RSPCA', heat.sources[0])}</div>` : ''}

  <h2>입양 전 체크리스트</h2>${checkList(checklist, 'adopt')}
  <h2>첫 달 준비물</h2>${checkList(supplies, 'supply')}

  <h2>비용</h2>
  ${(() => { const p = PetCost.plan(b.id || ''), rows = ['food', 'treat', 'goods', 'groom', 'vet'].filter(k => p[k]).map(k => [PetCost.CAT[k], p[k]]), fy = PetCost.firstYear(b.id || '').reduce((t, x) => t + x.won, 0);
    return b.id ? `<div class="card"><p><b>한 달에 약 ${W(p.total)}</b> <span class="small muted">(${PetCost.kgOf(b.id)}kg 기준 어림값)</span></p>${bars(rows)}
    <p class="small">첫해에는 접종과 진찰로 약 ${W(fy)}이 더 들어요. 다치거나 아프면 검사비와 입원비가 따로 들어요.</p>
    <p class="small muted">병원비 ${costSrc('vet')} 간식·일용품 ${costSrc('kb')} 사료 1kg ${W(PetCost.set.kibble)}과 미용비는 펫토리얼이 가정한 값이에요.</p>
    <div class="row"><a class="btn line" href="../3d/index.html?breed=${encodeURIComponent(b.id)}">3D로 살면서 쌓아 보기</a><a class="btn line" href="#cost">실제 양육비 기록하기</a></div></div>`
    : `<div class="card"><p>2025년 조사에서 개 한 마리의 월평균 양육비는 약 ${W(PetCost.AVG.govMonth)}이었어요. ${costSrc('gov')}</p><div class="row"><a class="btn line" href="#cost">실제 양육비 기록하기</a></div></div>`; })()}

  <h2>입양 첫 3일</h2>
  <div class="card"><ul class="plain">${FIRST_DAYS.map(t => `<li>${esc(t)}</li>`).join('')}</ul><p class="small">${sFirst}</p></div>

  <h2>예방접종 일정</h2>
  <div class="card">
    <ol class="timeline">
      <li><b>퍼피 접종</b><div class="small">${esc(vac.puppy_schedule.interval_weeks)} 맞아요.</div></li>
      <li><b>16주령 이후</b><div class="small">${esc(vac.puppy_schedule.final_dose)}예요.</div></li>
      <li><b>26주령(약 6개월) 이후</b><div class="small">${esc(vac.puppy_schedule.booster.replace('26주령(약 6개월) 이후 ', ''))}돼요.</div></li>
      <li><b>성견</b><div class="small">${esc(vac.adult)}</div></li>
    </ol>
    <p class="small"><b>필수 백신:</b> ${vac.core_vaccines.map(v => esc(v.disease)).join(', ')}</p>
    ${vac.regional_core.map(v => `<p class="small"><b>${esc(v.disease)}:</b> ${esc(v.note)}</p>`).join('')}
    <p class="small muted">일정은 예시예요. 실제 일정은 수의사와 정해 주세요. ${sVac}</p>
  </div>

  <h2>사회화</h2>
  <div class="card"><ul class="plain">${[0, 1, 4, 5, 6].map(i => `<li>${esc(soc.key_facts[i])}</li>`).join('')}</ul>
    <details><summary>해 볼 활동</summary><ul class="plain">${soc.activities.map(t => `<li>${esc(t)}</li>`).join('')}</ul></details>
    <p class="small">${sSoc}</p></div>

  <h2>먹으면 위험한 음식</h2>
  <div class="note">${esc(tox.emergency_tip)} ${S('ASPCA', tox.sources[0])}</div>
  ${tox.items.map(f => `<details><summary>${esc(f.name)} <span class="tag ${risk[f.risk][1]}">${risk[f.risk][0]}</span></summary>
    <p>증상: ${f.symptoms.map(esc).join(', ')}</p>${f.note ? `<p>${esc(f.note)}</p>` : ''}<p>${S('ASPCA', tox.sources[0])}</p></details>`).join('')}

  <div class="note brand">${esc(vac.disclaimer)} 위 건강 정보는 수의사 감수 전이에요.</div>
  <div class="row"><a class="btn" href="#shelter">입양처 찾기</a></div>`;
  $view.querySelectorAll('[data-check]').forEach(el => el.onchange = () => { state.checks[el.dataset.check] = el.checked; save(); });
}

function shelter() {
  const d = DB.shelters, tree = d.tree, stats = DB.care.korea_stats;
  if (!tree[state.sido]) { state.sido = ''; state.sigungu = ''; }
  if (state.sido && !tree[state.sido][state.sigungu]) state.sigungu = '';
  const opt = (v, cur) => `<option value="${esc(v)}" ${v === cur ? 'selected' : ''}>${esc(v)}</option>`;
  const stat = stats.items.find(i => i.k === '유실·유기 동물 구조');
  $view.innerHTML = `
  <h1>입양처 찾기</h1>
  <p class="muted">${stats.year}년에 구조된 유실·유기 동물은 ${esc(stat.v)}예요. 보호소 입양도 좋은 선택이에요. ${src('농림축산식품부', stats.sources[0].url)}</p>
  <div class="grid g2" style="margin-top:14px">
    <label>시·도<select id="sido"><option value="">골라 주세요</option>${Object.keys(tree).map(v => opt(v, state.sido)).join('')}</select></label>
    <label>시·군·구<select id="sigungu" ${state.sido ? '' : 'disabled'}><option value="">전체</option>${state.sido ? Object.keys(tree[state.sido]).map(v => opt(v, state.sigungu)).join('') : ''}</select></label>
  </div>
  <div id="found" role="status"></div>
  <div class="note brand">보호 중인 개는 <a href="https://www.animal.go.kr" target="_blank" rel="noopener">국가동물보호정보시스템</a>에서 볼 수 있어요. 방문하기 전에 운영 여부와 입양 절차를 꼭 확인해 주세요.</div>
  <p class="small muted" style="margin-top:12px">보호센터 목록: ${esc(d.source)} (${esc(d.fetched)} 받음) ${src('공공데이터포털', 'https://www.data.go.kr')}</p>`;
  const found = () => {
    const box = $view.querySelector('#found');
    if (!state.sido) { box.innerHTML = '<p class="muted" style="margin-top:14px">지역을 고르면 동물보호센터가 나와요.</p>'; return; }
    const groups = Object.entries(tree[state.sido]).filter(([g]) => !state.sigungu || g === state.sigungu);
    const items = groups.flatMap(([g, names]) => names.map(n => [n, g]));
    const dogs = state.sigungu && d.registration.dogs[`${state.sido} ${state.sigungu}`];
    box.innerHTML = `<h2>${esc(state.sido)} ${esc(state.sigungu)} · ${items.length}곳</h2>
      ${dogs ? `<p class="small muted">이 지역에 등록된 개는 ${dogs.toLocaleString('ko-KR')}마리예요. (${esc(d.registration.asOf)} 기준, ${esc(d.registration.source)})</p>` : ''}
      <ul class="list">${items.map(([n, g]) => `<li><b>${esc(n)}</b>${/수의사회|구청|시청|군청|도청|면사무소|읍사무소|주민센터/.test(n) ? ' <span class="tag">맡아 관리하는 기관</span>' : ''}<div class="small muted">${esc(state.sido)} ${esc(g === state.sido ? '' : g)}</div></li>`).join('')}</ul>`;
  };
  $view.querySelector('#sido').onchange = e => { state.sido = e.target.value; state.sigungu = ''; save(); render(); };
  $view.querySelector('#sigungu').onchange = e => { state.sigungu = e.target.value; save(); found(); };
  found();
}

// ---------------- 양육비 ----------------
const W = PetCost.won, costSrc = k => src(PetCost.SRC[k].t, PetCost.SRC[k].u);
const bars = (rows, fmt = W) => { const top = Math.max(1, ...rows.map(r => r[1])); return `<ul class="bars">${rows.map(([k, v]) => `<li><span>${esc(k)}</span><i style="width:${Math.max(v ? 2 : 0, v / top * 100)}%"></i><b>${fmt(v)}</b></li>`).join('')}</ul>`; };
let costNote = '', costShown = 20;
function cost() {
  PetCost.load();
  const R = PetCost.real.get(), log = [...R.log].sort((a, b) => b.date.localeCompare(a.date) || b.id.localeCompare(a.id)), food = PetCost.real.food();
  const month = PetCost.today().slice(0, 7), sum = l => l.reduce((t, x) => t + x.won, 0), mine = sum(log.filter(x => x.date.startsWith(month))), all_ = sum(log);
  const months = {}; for (const x of log) months[x.date.slice(0, 7)] = (months[x.date.slice(0, 7)] || 0) + x.won;
  const mk = Object.keys(months).sort().slice(-6), cats = Object.entries(PetCost.CAT).map(([k, n]) => [n, sum(log.filter(x => x.cat === k))]).filter(x => x[1]);
  const S = PetCost.load().sim, sims = Object.entries(S).filter(([, s]) => s.total > 0), size = kg => kg < 7.5 ? 0 : kg < 15 ? 1 : 2, kg = R.kg || 5;
  const num = (id, label, v, unit, step) => `<label>${label}<span class="unit"><input type="number" inputmode="decimal" id="${id}" min="0" step="${step}" value="${v ?? ''}"><em>${unit}</em></span></label>`;
  $view.innerHTML = `
  <h1>양육비</h1>
  <p class="muted">실제로 쓴 돈을 적으면 누적과 달별 금액을 보여드려요. 기록은 이 기기 브라우저에만 저장돼요.</p>
  <div class="facts money"><div><small>지금까지</small><b>${W(all_)}</b></div><div><small>이번 달</small><b>${W(mine)}</b></div><div><small>개 한 마리 월평균</small><b>${W(PetCost.AVG.govMonth)}</b></div></div>
  <p class="small muted">월평균 ${costSrc('gov')}</p>
  <p role="status" class="note mint" ${costNote ? '' : 'hidden'}>${esc(costNote)}</p>

  <h2>밥 한 끼에 얼마예요?</h2>
  <div class="card"><div class="grid g3 form">${num('kg', '강아지 몸무게', R.kg, 'kg', '0.1')}${num('price', '사료 한 봉지 값', R.price, '원', '100')}${num('bag', '한 봉지 무게', R.bag, 'kg', '0.1')}</div>
    <div id="foodout">${food ? `<p><b>한 끼 ${Math.round(food.meal)}g, 약 ${W(food.wonMeal)}</b></p><p class="small">하루 두 끼 ${Math.round(food.g)}g이면 한 달 약 ${W(food.wonMonth)}이고, 한 봉지를 약 ${food.days}일 먹어요.</p>
      <div class="row"><button type="button" class="btn" id="fed">밥 줬어요 (+${W(food.wonMeal)})</button></div>` : '<p class="small muted">세 칸을 채우면 한 끼 값과 한 봉지로 며칠 먹는지 알려드려요.</p>'}</div>
    <p class="small muted">중성화한 성견의 일반적인 열량 식(1.6 × 70 × 몸무게^0.75)과 사료 1kg 3,500kcal로 계산한 어림값이에요. 강아지, 임신견, 아픈 개는 달라요. 실제 급여량은 사료 포장지와 수의사 안내를 따라 주세요.</p></div>

  <h2>쓴 돈 적기</h2>
  <form class="card form" id="costform"><div class="grid g2">
      <label>종류<select id="cat">${Object.entries(PetCost.CAT).map(([k, n]) => `<option value="${k}">${n}</option>`).join('')}</select></label>
      <label>날짜<input type="date" id="date" value="${PetCost.today()}" max="${PetCost.today()}" required></label>
      <label>내용<input type="text" id="what" maxlength="40" placeholder="예: 사료 5kg"></label>
      <label>금액<span class="unit"><input type="number" inputmode="numeric" id="won" min="1" max="100000000" step="1" required><em>원</em></span></label></div>
    <div class="row"><button type="submit" class="btn">기록하기</button></div>
    <p class="small muted">"밥 줬어요"로 끼니마다 쌓는다면 사료 봉지 값은 따로 적지 마세요. 두 번 더해져요.</p></form>

  ${log.length ? `<h2>달마다 쓴 돈</h2><div class="card">${bars(mk.map(m => [m.replace('-', '년 ').replace(' 0', ' ') + '월', months[m]]))}</div>
  <h2>어디에 썼어요?</h2><div class="card">${bars(cats)}</div>
  <h2>기록 ${log.length}개</h2><ul class="list">${log.slice(0, costShown).map(x => `<li class="log"><div><b>${esc(x.name || PetCost.CAT[x.cat])}</b><div class="small muted">${esc(x.date)} · ${PetCost.CAT[x.cat] || '기타'}</div></div><b>${W(x.won)}</b><button type="button" class="btn line" data-del="${esc(x.id)}" aria-label="${esc(x.name || PetCost.CAT[x.cat])} 기록 지우기">지우기</button></li>`).join('')}</ul>
  <div class="row">${log.length > costShown ? '<button type="button" class="btn line" id="moreLog">더 보기</button>' : ''}<button type="button" class="btn line" id="csv">엑셀용 파일로 받기</button></div>` : '<div class="note brand">아직 기록이 없어요. 오늘 쓴 돈부터 적어 보세요.</div>'}

  <h2>시뮬레이션에서 쌓인 돈</h2>
  ${sims.length ? `<ul class="list">${sims.map(([id, s]) => `<li class="log"><div><b>${esc(nameOf(findBreed(id) || DB.breeds.breeds.find(b => b.id === id) || { ko: id }))}</b><div class="small muted">${s.day}일째 · ${Object.entries(s.sum).map(([k, v]) => `${PetCost.CAT[k]} ${W(v)}`).join(', ')}</div></div><b>${W(s.total)}</b><a class="btn line" href="../3d/index.html?breed=${esc(id)}">이어 하기</a></li>`).join('')}</ul>` : '<div class="note brand">3D 체험에서 밥을 주거나 하루를 보내면 여기에 쌓여요.</div><div class="row"><a class="btn line" href="../3d/index.html">3D로 살아보기</a></div>'}

  <h2>동물병원 진료비 전국 평균</h2>
  <details><summary>${kg}kg 기준 진료비 보기</summary><table class="fee">${Object.keys(PetCost.VET).map(k => `<tr><td>${PetCost.VET[k][0]}</td><td>${W(PetCost.vet(k, kg))}</td></tr>`).join('')}</table>
    <p>병원과 지역에 따라 차이가 커요. ${costSrc('vet')} · <a href="https://www.animalclinicfee.or.kr" target="_blank" rel="noopener">우리 동네 진료비 보기</a></p></details>`;
  const $ = id => $view.querySelector('#' + id), again = t => { costNote = t; const y = scrollY; cost(); costNote = ''; scrollTo(0, y); }, kept = ok => ok ? '' : ' 다만 브라우저 저장이 막혀 있어서 창을 닫으면 사라져요.';
  for (const id of ['kg', 'price', 'bag']) $(id).onchange = e => { const v = +e.target.value; PetCost.real.set({ [id]: v > 0 ? v : null }); again(''); };
  if ($('fed')) $('fed').onclick = () => { const f = PetCost.real.food(); again(`밥 한 끼 ${W(f.wonMeal)}을 더했어요.` + kept(PetCost.real.add('food', `밥 한 끼 ${Math.round(f.meal)}g`, f.wonMeal))); };
  $('costform').onsubmit = e => { e.preventDefault(); const won = +$('won').value; if (!(won > 0)) return; const cat = $('cat').value; again(`${W(won)}을 기록했어요.` + kept(PetCost.real.add(cat, $('what').value.trim() || PetCost.CAT[cat], won, $('date').value))); };
  $view.querySelectorAll('[data-del]').forEach(el => el.onclick = () => { PetCost.real.del(el.dataset.del); again('기록을 지웠어요.'); });
  if ($('moreLog')) $('moreLog').onclick = () => { costShown += 50; again(''); };
  if ($('csv')) $('csv').onclick = () => {
    const cell = v => { v = String(v); if (/^[=+\-@\t\r]/.test(v)) v = "'" + v; return '"' + v.replace(/"/g, '""') + '"'; };
    const a = document.createElement('a'); a.href = URL.createObjectURL(new Blob(['\ufeff' + [['날짜', '종류', '내용', '금액(원)'], ...log.map(x => [x.date, PetCost.CAT[x.cat], x.name, x.won])].map(r => r.map(cell).join(',')).join('\r\n')], { type: 'text/csv' }));
    a.download = '펫토리얼_양육비.csv'; a.click(); setTimeout(() => URL.revokeObjectURL(a.href), 1000);
  };
}

// ---------------- 이동 ----------------
const VIEWS = { home, quiz, result, all, prep, shelter, cost };
const route = () => VIEWS[location.hash.slice(1)] ? location.hash.slice(1) : 'home';
function render() {
  const name = route();
  VIEWS[name]();
  const tab = name === 'result' || name === 'all' ? 'quiz' : name;
  document.querySelectorAll('nav a[data-tab]').forEach(a => a.dataset.tab === tab ? a.setAttribute('aria-current', 'page') : a.removeAttribute('aria-current'));
}
addEventListener('hashchange', () => { render(); scrollTo(0, 0); $view.focus({ preventScroll: true }); });

Promise.all(['breeds', 'care', 'shelters'].map(n => fetch(`data/${n}.json`).then(r => { if (!r.ok) throw new Error(n); return r.json(); })))
  .then(([breeds, care, shelters]) => { DB = { breeds, care, shelters }; render(); })
  .catch(() => { $view.innerHTML = '<p>자료를 불러오지 못했어요. 새로고침해 주세요.</p>'; });
