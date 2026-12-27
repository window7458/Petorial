// 웹 검색 규칙으로 기대값을 만들어요. 실행: node test/fixtures/care_expected.js
const fs = require('fs'), path = require('path'), root = path.join(__dirname, '..', '..');
const S = require(path.join(root, 'demo/chat/search.js'));
const index = S.buildIndex(JSON.parse(fs.readFileSync(path.join(root, 'assets/data/chunks.json'), 'utf8')));
const base = fs.readFileSync(path.join(root, 'data/kb/chatbot/eval_questions.jsonl'), 'utf8').split('\n').filter((l) => l.trim()).map((l) => JSON.parse(l).question);
const extra = [...fs.readFileSync(path.join(root, 'demo/chat/eval.js'), 'utf8').matchAll(/^\s*\['([^']+)', (?:'[a-z_|]+'|null)\]|, \['([^']+)', (?:'[a-z_|]+'|null)\]/gm)].map((m) => m[1] || m[2]);
const more = ['우리 애가 초콜릿을 먹었어요', '노란 거 한 번 토했어요', '설사를 해요', '다리를 절어요', '혼자 두면 계속 울어요', '하루에 밥 몇 번 줘요?', '바나나를 먹었어요', '피를 토했어요', '숨을 못 쉬어요', '포도 먹어도 돼요?'];
const rows = [...new Set([...base, ...extra, ...more])].map((q) => { const r = S.search(index, q); return { q, top: r.top ? r.top.id : null, emergency: r.emergency, note: r.note, related: r.related.map((c) => c.id) }; });
fs.writeFileSync(path.join(__dirname, 'care_expected.json'), JSON.stringify(rows, null, 1) + '\n');
console.log(rows.length);
