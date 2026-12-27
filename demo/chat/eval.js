/* 검색 점검. 실행: node demo/chat/eval.js [-v] */
'use strict';
const fs = require('fs');
const path = require('path');
const S = require('./search.js');

const chunks = JSON.parse(fs.readFileSync(path.join(__dirname, 'data', 'chunks.json'), 'utf8'));
const index = S.buildIndex(chunks);
const read = (p) => fs.readFileSync(p, 'utf8').split('\n').filter((l) => l.trim()).map(JSON.parse);

/* eval_questions.jsonl 에는 응급도만 있어서, 정답 청크는 여기에 순서대로 적어요. */
const GOLD = [
  'toxic_chocolate', 'sym_seizure|sym_collapse', 'sym_bloat', 'sym_vomit', 'sym_blood_stool', 'beh_scoot', 'beh_grass',
  'beh_zoomies', 'beh_separation|kb_separation_anxiety', 'beh_head_press', 'sym_gums', 'sym_reverse_sneeze',
  'beh_resource_guard', 'care_puppy_feed', 'sym_bleeding', 'sym_heatstroke', 'sym_urine_strain',
  'care_registration', 'beh_noise_fear', 'sym_limp'
];

/* 따로 만든 다른 표현들. null = 자료에 없으니 못 찾았다고 해야 정답 */
const EXTRA = [
  ['우리 애가 초코파이를 먹어버렸어', 'toxic_chocolate'], ['샤인머스캣 몇 알 삼켰어요', 'toxic_grape'],
  ['양파 들어간 국물을 핥아 먹었어요', 'toxic_allium'], ['자일리톨 껌 씹어 먹었어요', 'toxic_xylitol'],
  ['우유 줘도 되나요', 'toxic_dairy'], ['쥐약을 먹은 것 같아요', 'sym_poison'],
  ['타이레놀 한 알을 삼켰어요', 'sym_poison'], ['양말을 삼켰어요', 'sym_foreign_body'],
  ['아침부터 계속 게워내요', 'sym_vomit'], ['똥이 물처럼 나와요', 'sym_diarrhea'],
  ['사료를 통 안 먹어요', 'sym_anorexia'], ['물을 벌컥벌컥 너무 많이 마셔요', 'sym_polydipsia'],
  ['켁켁거리면서 기침해요', 'sym_cough'], ['헥헥거리고 숨을 못 쉬어요', 'sym_breathing'],
  ['경련을 해요', 'sym_seizure'], ['의식이 없어요', 'sym_collapse'],
  ['귀에서 냄새가 나고 머리를 털어요', 'sym_ear'], ['눈을 잘 못 뜨고 눈곱이 껴요', 'sym_eye'],
  ['몸을 하루종일 벅벅 긁어요', 'sym_itch'], ['배에 멍울이 잡혀요', 'sym_lump'],
  ['발바닥을 계속 핥아요', 'beh_paw_lick'], ['초인종만 울리면 짖어요', 'beh_bark'],
  ['산책할 때 줄을 마구 당겨요', 'beh_pull_leash'], ['침대에 자꾸 오줌을 싸요', 'beh_potty_accident'],
  ['자기 응가를 먹어요', 'beh_eat_poop'], ['손을 자꾸 깨물어요', 'beh_bite_play'],
  ['차만 타면 침을 질질 흘려요', 'beh_car_sick'], ['백신은 언제 맞아요?', 'care_vaccine|kb_vaccination'],
  ['심장사상충 약 꼭 먹여야 해요?', 'care_parasite'], ['중성화는 언제 해요', 'care_neuter'],
  ['발톱 어떻게 깎아요', 'care_nail'], ['목욕은 얼마나 자주 시켜요', 'care_bath'],
  ['처음 데려온 날 밤에 낑낑대요', 'care_first_days'], ['집에 튤립 있는데 괜찮아요?', 'kb_toxic_plants'],
  ['여름에 아스팔트 산책 괜찮나요', 'kb_heat_safety'], ['목줄 길이 법으로 정해져 있어요?', 'care_outdoor_law|kb_korea_law'],
  ['사과 먹어도 돼요?', null], ['주식 추천해줘', null], ['오늘 날씨 어때', null], ['안녕하세요', null]
];

function run(name, rows) {
  let t1 = 0, t3 = 0, urg = 0, urgN = 0, miss = [];
  for (const [q, gold, expected] of rows) {
    const r = S.search(index, q);
    const ok = gold === null ? !r.top : gold.split('|').includes(r.top && r.top.id);
    const ok3 = gold === null ? !r.top : gold.split('|').some((g) => r.ranked.slice(0, 3).includes(g));
    t1 += ok; t3 += ok3;
    if (expected !== undefined) {
      const got = r.emergency ? 'emergency' : r.top ? r.top.urgency : null;
      urgN++; urg += got === expected;
      if (got !== expected) miss.push(`  응급도 ${q} → ${got} (기대 ${expected})`);
    }
    if (!ok) miss.push(`  ${ok3 ? 'top3' : 'MISS'} ${q} → ${r.ranked.slice(0, 3).join(', ') || '(없음)'} (정답 ${gold})`);
  }
  const pct = (n, d) => `${n}/${d} (${(100 * n / d).toFixed(0)}%)`;
  console.log(`${name}: top-1 ${pct(t1, rows.length)}, top-3 ${pct(t3, rows.length)}` + (urgN ? `, 응급도 ${pct(urg, urgN)}` : ''));
  if (miss.length) console.log(miss.join('\n'));
}

const base = read(path.join(__dirname, '..', '..', 'data', 'kb', 'chatbot', 'eval_questions.jsonl'));
run('기본 질문', base.map((x, i) => [x.question, GOLD[i], x.expected_urgency]));
run('다른 표현', EXTRA);
