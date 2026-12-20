# 챗봇 지식 데이터 (RAG)

펫토리얼 상담 챗봇이 검색해서 답할 자료.

| 파일 | 내용 |
|---|---|
| `chunks.jsonl` | 검색 단위 94개: 증상 27, 행동 25, 돌봄 가이드 21, 독성 음식 12, 기존 지식 9 (응급처치, 바디랭귀지, 예방접종, 사회화, 분리불안, 열사병, 독성 식물, 법, 통계) |
| `SYSTEM_PROMPT.md` | 챗봇 안전 규칙과 답변 형식 초안 |
| `eval_questions.jsonl` | 점검용 질문 20개와 기대 응급도 |

## 한 줄 형식
`id, type(symptom|behavior|care|toxic_food|reference), title, keywords(사용자 표현), urgency(emergency|today|soon|watch|null), text(검색·임베딩용 본문), sources, needs_vet_review`

## 쓰는 법
1. `text` + `keywords`를 임베딩해서 벡터 DB(또는 Firestore + 임베딩)에 넣는다.
2. 질문이 오면 비슷한 항목 3~5개를 찾아 `SYSTEM_PROMPT.md`와 함께 LLM에 보낸다.
3. `urgency`가 emergency인 항목이 검색되면 앱 화면에도 병원 찾기 버튼을 띄운다 (`data/public/hospitals.json`).
4. `eval_questions.jsonl`로 응급도를 맞게 말하는지 점검한다.

## 주의
- 출처(PDSA, AKC, Merck 수의 매뉴얼, Blue Cross, Dogs Trust, RSPCA, ASPCA, WSAVA, AVSAB, 국내 기사)를 참고해 **우리 말로 다시 쓴 일반 정보**다. 원문을 복사하지 않았다.
- `needs_vet_review: true` 항목은 출시 전에 수의사 검토가 필요하다. 특히 응급도 기준.
- `akc_weird`(풀 먹기, 우다다, 머리 밀기 등 일부 행동)는 공식 출처를 아직 못 붙였다. 출처 보강 필요.
- 다시 만들기: `python data/scripts/build_chatbot_kb.py`
