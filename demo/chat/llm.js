/* LLM 연결 자리. 지금은 꺼져 있어요 (비용이 들어서, 담당자 승인 전에는 켜지 않아요).
 *
 * TODO: 켤 때
 *  1. 브라우저에 API 키를 넣지 말고, 서버(예: Cloud Functions)를 하나 두고 거기서 호출해요.
 *  2. system 메시지는 data/SYSTEM_PROMPT.md (원본: data/kb/chatbot/SYSTEM_PROMPT.md) 의 '---' 아래를 써요.
 *  3. 검색된 chunks 3~5개의 text 와 sources 를 <참고자료>로 붙여요.
 *  4. 응급 배너와 병원 찾기는 LLM 답과 상관없이 지금처럼 검색 결과로 띄워요.
 */
(function (root) {
  'use strict';
  const LLM_ENABLED = false;
  const SYSTEM_PROMPT_URL = 'data/SYSTEM_PROMPT.md';

  /** @returns {Promise<string|null>} null 이면 화면은 자료 카드만 보여 줘요. */
  async function generateAnswer(question, chunks) {
    if (!LLM_ENABLED) return null;
    // TODO: fetch(SYSTEM_PROMPT_URL) → 우리 서버에 { system, question, chunks } 전송 → 답 문자열 반환
    return null;
  }

  root.PetLLM = { LLM_ENABLED, SYSTEM_PROMPT_URL, generateAnswer };
})(this);
