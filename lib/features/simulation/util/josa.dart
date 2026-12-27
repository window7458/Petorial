/// 한국어 조사 붙이기. 받침 유무에 따라 (받침 있음, 없음) 중 고름.
/// 예: josa('콩이', '이', '가') → '콩이가', josa('보리밥', '은', '는') → '보리밥은'
String josa(String word, String withBatchim, String without) {
  if (word.isEmpty) return word + without;
  final c = word.codeUnitAt(word.length - 1);
  if (c < 0xAC00 || c > 0xD7A3) return word + without;
  final jong = (c - 0xAC00) % 28;
  // '으로/로'는 ㄹ 받침 뒤에서 '로' (예: 푸들로)
  if (withBatchim == '으로' && jong == 8) return word + without;
  final hasBatchim = jong != 0;
  return word + (hasBatchim ? withBatchim : without);
}
