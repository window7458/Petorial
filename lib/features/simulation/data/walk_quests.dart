/// 산책 퀘스트: 산책 한 번 동안 해 볼 일. 끝내면 산책 경험치를 받아요.
enum WalkQuest {
  bones('🦴', '황금 뼈다귀 모으기', '길 위의 황금 뼈다귀를 탭해요', 5, 20),
  leash('🦮', '줄 당김 멈추기', '당기면 바로 짧게 잡기를 눌러요', 2, 20),
  person('🚶', '사람 앞에서 예의 지키기', '사람이 오면 짧게 잡아 내 옆에 붙여요', 1, 15),
  friend('🐕', '강아지 친구 만나기', '먼저 묻고 신호를 읽어요', 1, 25),
  potty('🚽', '볼일 신호 알아채고 치우기', '킁킁대면 멈추고, 끝나면 치워요', 1, 25),
  finish('🏁', '산책로 끝까지 걷기', '중간에 돌아가지 않고 걸어요', 1, 15);

  const WalkQuest(this.emoji, this.title, this.hint, this.goal, this.xp);
  final String emoji;
  final String title;
  final String hint;
  final int goal;
  final int xp;
}

/// 퀘스트를 모두 끝냈을 때 더 받는 경험치
const allQuestBonus = 30;

/// 산책 경험치 → 단계. 단계마다 필요한 경험치가 조금씩 늘어요.
class WalkLevel {
  const WalkLevel._(this.level, this.into, this.need);
  final int level;

  /// 이번 단계에서 모은 양 / 다음 단계까지 필요한 양
  final int into;
  final int need;

  factory WalkLevel.of(int xp) {
    var level = 1, left = xp, need = 100;
    while (left >= need) {
      left -= need;
      level++;
      need += 50;
    }
    return WalkLevel._(level, left, need);
  }

  static const _titles = ['동네 산책 새내기', '공원 탐험가', '리드줄 고수', '펫티켓 달인', '산책 마스터'];
  String get title => _titles[(level - 1).clamp(0, _titles.length - 1)];
  double get ratio => into / need;
}
