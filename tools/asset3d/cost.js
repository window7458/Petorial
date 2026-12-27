// 양육비: 시뮬레이션(3D)과 실제 양육 기록이 같이 쓰는 계산. 기록은 이 기기 브라우저에만 저장됨.
// 확인된 금액은 출처를 달고, 출처가 없는 값은 assume 로 표시해 화면에 "가정"이라고 적음. 가정은 사용자가 바꿀 수 있음.
const PetCost = (() => {
  const KEY = 'petorial.cost.v1';
  const SRC = {
    vet: { t: '농림축산식품부 동물병원 진료비 현황조사 (2025년 전국 평균)', u: 'https://www.mafra.go.kr/bbs/home/792/576236/artclView.do' },
    kb: { t: 'KB금융 2025 한국 반려동물 보고서', u: 'https://kbthink.com/investment/deepdive/research/250629-5.html' },
    gov: { t: '2025년 반려동물 양육현황조사 (경향신문)', u: 'https://www.khan.co.kr/article/202602121457001' },
  };
  // 전국 평균 진료비 (원). 배열은 [5kg, 10kg, 20kg]
  const VET = {
    first: ['초진 진찰료', [9873, 10332, 11227]], again: ['재진 진찰료', [7931, 8318, 9010]], stay: ['입원비 (1일)', [51468, 64374, 84589]],
    dhppl: ['종합백신', 26337], rabies: ['광견병 백신', 24803], kennel: ['켄넬코프 백신', 22666], corona: ['코로나바이러스 백신', 22266], flu: ['인플루엔자 백신', 34931],
    cbc: ['전혈구 검사', 35973], chem: ['혈액화학 검사', 86502], xray: ['방사선 촬영', [41026, 46234, 55451]], echo: ['초음파 촬영', [58822, 64817, 77903]],
    heart: ['심장사상충 예방 (1회)', 16542], ticks: ['외부기생충 예방 (1회)', 18927], worms: ['광범위 구충 (1회)', 3960],
  };
  // KB: 반려견 1마리 월 16만 1천 원 (병원비 제외), 사료 34.7% · 간식·건강보조식품 26.0% · 일용품 9.0%
  const AVG = { month: 161000, food: Math.round(161000 * 0.347), treat: Math.round(161000 * 0.26), goods: Math.round(161000 * 0.09), govMonth: 135000 };
  const KG = { shiba: 9, jindo: 18, corgi: 12, golden: 30, maltese: 3, poodle: 3, shihtzu: 6, bichon: 6, pomeranian: 2.5, chihuahua: 2.5, yorkie: 3, dachshund: 7, frenchie: 11, beagle: 11, schnauzer: 7, spitz: 8, bordercollie: 18, samoyed: 23, labrador: 30, mix: 10 };
  const TRIM = new Set(['maltese', 'poodle', 'shihtzu', 'bichon', 'yorkie', 'schnauzer']);
  const CAT = { food: '사료', treat: '간식', goods: '일용품', groom: '미용', vet: '병원·예방', etc: '기타' };
  const TREATS_PER_DAY = 3;
  const base = () => ({ kibble: 12000, kcal: 3500, groom: null, trimDays: 45, meals: 2 });
  const blank = () => ({ set: base(), sim: {}, real: { kg: null, price: null, bag: null, log: [] } });
  let S = blank();
  const load = () => { try { const o = JSON.parse(localStorage.getItem(KEY) || '{}'); S = { ...blank(), ...o, set: { ...base(), ...o.set }, real: { ...blank().real, ...o.real } }; } catch { S = blank(); } return S; };
  const save = () => { try { localStorage.setItem(KEY, JSON.stringify(S)); return true; } catch { return false; } };
  load();
  const size = kg => kg < 7.5 ? 0 : kg < 15 ? 1 : 2;
  const vet = (id, kg) => { const p = VET[id][1]; return Array.isArray(p) ? p[size(kg)] : p; };
  // 하루 필요 열량 = 1.6 × 70 × 체중^0.75 (중성화한 성견의 일반적인 식). 사료량(g)은 1kg 당 열량으로 나눔
  const gramsPerDay = (kg, kcal = S.set.kcal) => 1.6 * 70 * Math.pow(kg, 0.75) / kcal * 1000;
  const foodPerDay = (kg, won = S.set.kibble) => gramsPerDay(kg) / 1000 * won;
  const groomWon = kg => S.set.groom || [40000, 60000, 90000][size(kg)];
  const kgOf = id => KG[id] || 10;
  const plan = id => {      // 한 달 예상 (30일)
    const kg = kgOf(id), r = { food: foodPerDay(kg) * 30, treat: AVG.treat, goods: AVG.goods, groom: TRIM.has(id) ? groomWon(kg) * 30 / S.set.trimDays : 0, vet: VET.heart[1] + VET.ticks[1] };
    for (const k in r) r[k] = Math.round(r[k] / 100) * 100;
    return { ...r, total: Object.values(r).reduce((a, b) => a + b, 0) };
  };
  // 첫해에 한 번씩 드는 병원비 예시 (횟수는 병원마다 다름)
  const firstYear = id => { const kg = kgOf(id); return [['first', 1], ['dhppl', 5], ['corona', 2], ['kennel', 2], ['flu', 2], ['rabies', 1]].map(([k, n]) => ({ name: VET[k][0], n, won: vet(k, kg) * n })); };

  // ---- 시뮬레이션 기록 (견종마다 따로) ----
  const sim = id => S.sim[id] || (S.sim[id] = { day: 1, fed: 0, treats: 0, sum: {}, total: 0, last: [] });
  const add = (id, cat, name, won) => {
    const s = sim(id); won = Math.round(won); s.sum[cat] = (s.sum[cat] || 0) + won; s.total += won;
    s.last.unshift({ d: s.day, cat, name, won }); s.last.length = Math.min(s.last.length, 60); save(); return won;
  };
  const meal = id => { const s = sim(id), kg = kgOf(id), g = gramsPerDay(kg) / S.set.meals; s.fed++; return { won: add(id, 'food', `사료 ${Math.round(g)}g`, foodPerDay(kg) / S.set.meals), g: Math.round(g) }; };
  const treat = id => { sim(id).treats++; return add(id, 'treat', '간식 1개', AVG.treat / 30 / TREATS_PER_DAY); };
  const groom = id => add(id, 'groom', TRIM.has(id) ? '전체 미용' : '빗질·부분 미용', TRIM.has(id) ? groomWon(kgOf(id)) : groomWon(kgOf(id)) / 2);
  const visit = (id, list, label) => { const kg = kgOf(id), won = list.reduce((t, k) => t + vet(k, kg), 0); add(id, 'vet', label, won); return won; };
  const buy = (id, cat, name, w) => add(id, cat, name, w);      // 망가진 물건·탈취제처럼 따로 산 것 (값은 화면에서 '가정'이라고 적음)
  // n일 보내기: 아직 안 준 끼니와 그날그날 드는 돈을 채움
  const pass = (id, n = 1) => {
    const s = sim(id), kg = kgOf(id), from = s.total, sum = { food: 0, treat: 0, goods: 0, groom: 0, vet: 0 };
    for (let i = 0; i < n; i++) {
      sum.food += Math.max(0, S.set.meals - s.fed) * foodPerDay(kg) / S.set.meals; sum.treat += Math.max(0, TREATS_PER_DAY - s.treats) * AVG.treat / 30 / TREATS_PER_DAY; sum.goods += AVG.goods / 30;
      s.fed = s.treats = 0;
      if (s.day % 30 === 0) sum.vet += VET.heart[1] + VET.ticks[1];
      if (TRIM.has(id) && s.day % S.set.trimDays === 0) sum.groom += groomWon(kg);
      s.day++;
    }
    const nm = { food: '사료', treat: '간식', goods: '패드·배변봉투 같은 일용품', groom: '미용', vet: '심장사상충·외부기생충 예방' };
    for (const k in sum) if (sum[k] >= 1) add(id, k, n > 1 ? `${nm[k]} (${n}일)` : nm[k], sum[k]);
    save(); return s.total - from;
  };
  const resetSim = id => { delete S.sim[id]; save(); };

  // ---- 실제 양육 기록 ----
  const today = () => { const d = new Date(); return new Date(d - d.getTimezoneOffset() * 6e4).toISOString().slice(0, 10); };
  const real = {
    get: () => S.real,
    set: o => { Object.assign(S.real, o); return save(); },
    add: (cat, name, won, date = today()) => { S.real.log.push({ id: Date.now().toString(36) + Math.random().toString(36).slice(2, 5), date, cat, name, won: Math.round(won) }); return save(); },
    del: id => { S.real.log = S.real.log.filter(x => x.id !== id); return save(); },
    // 사료 한 봉지 값·무게와 강아지 몸무게로 한 끼 값
    food: () => { const { kg, price, bag } = S.real; if (!kg || !price || !bag) return null; const g = gramsPerDay(kg); return { g, meal: g / S.set.meals, wonMeal: g / 1000 * price / bag / S.set.meals, wonMonth: g / 1000 * price / bag * 30, days: Math.floor(bag * 1000 / g) }; },
  };
  const won = n => Math.round(n).toLocaleString('ko-KR') + '원';
  return { load, save, SRC, VET, AVG, CAT, TRIM, get set() { return S.set; }, setOpt: o => { Object.assign(S.set, o); save(); }, kgOf, plan, firstYear, sim, meal, treat, groom, visit, buy, pass, resetSim, real, vet, won, today, gramsPerDay };
})();
