/// 집 꾸미기 상점 물건.
enum ShopKind { furniture, wallpaper }

class ShopItem {
  const ShopItem({
    required this.id,
    required this.emoji,
    required this.name,
    required this.price,
    required this.desc,
    this.effect,
    this.kind = ShopKind.furniture,
  });

  /// stage.html 의 가구 id / 벽지 id 와 같아야 함
  final String id;
  final String emoji;
  final String name;
  final int price;
  final String desc;

  /// 게임 속 효과 (없으면 장식용)
  final String? effect;
  final ShopKind kind;
}

const shopItems = <ShopItem>[
  ShopItem(
    id: 'house',
    emoji: '🏠',
    name: '숨숨집',
    price: 39000,
    desc: '강아지만의 아늑한 집',
    effect: '잘 때 숨숨집에 들어가서 자요 · 잠잘 때 체력 회복 +25%',
  ),
  ShopItem(
    id: 'stairs',
    emoji: '🪜',
    name: '강아지 계단',
    price: 45000,
    desc: '소파를 뛰어오르내리지 않게 해 줘요',
    effect: '관절 부담 감소 · 다리 절뚝임 이벤트가 줄어요',
  ),
  ShopItem(
    id: 'nonslip',
    emoji: '🧱',
    name: '미끄럼 방지 매트',
    price: 59000,
    desc: '미끄러운 바닥은 슬개골에 무리를 줘요',
    effect: '관절 보호 · 다리 절뚝임 이벤트가 줄어요',
  ),
  ShopItem(
    id: 'toybox',
    emoji: '🧸',
    name: '장난감 바구니',
    price: 25000,
    desc: '공, 터그, 덴탈 장난감 모음',
    effect: '혼자서도 놀 거리가 생겨 심심함이 20% 천천히 생겨요',
  ),
  ShopItem(
    id: 'nosework',
    emoji: '🧩',
    name: '노즈워크 매트',
    price: 19000,
    desc: '냄새로 간식을 찾는 놀이 매트',
    effect: '혼자 있을 때 덜 불안해요 · 분리불안 이벤트가 줄어요',
  ),
  ShopItem(
    id: 'sofa',
    emoji: '🛋️',
    name: '패브릭 소파',
    price: 189000,
    desc: '보호자와 함께 쉬는 소파',
  ),
  ShopItem(
    id: 'rug',
    emoji: '⭕',
    name: '동그란 러그',
    price: 42000,
    desc: '폭신한 원형 러그',
  ),
  ShopItem(
    id: 'window',
    emoji: '🪟',
    name: '창문 커튼',
    price: 30000,
    desc: '햇살이 드는 창문과 분홍 커튼',
  ),
  ShopItem(
    id: 'lamp',
    emoji: '💡',
    name: '스탠드 조명',
    price: 35000,
    desc: '따뜻한 색 스탠드',
  ),
  ShopItem(
    id: 'plant',
    emoji: '🪴',
    name: '아레카야자 화분',
    price: 15000,
    desc: '반려견에게 비교적 안전한 식물이에요. 몬스테라·알로에·백합 등은 독성이 있어 피하세요',
  ),
  ShopItem(
    id: 'frame',
    emoji: '🖼️',
    name: '발바닥 액자',
    price: 12000,
    desc: '벽에 거는 귀여운 액자',
  ),
  // ---- 해결 소품: 말썽·건강 문제를 바르게 대처하면 설치돼요. 미리 사 두면 같은 일이 덜 생겨요 ----
  ShopItem(
    id: 'trashlid',
    emoji: '🗑️',
    name: '뚜껑 잠금 쓰레기통',
    price: 25000,
    desc: '코가 좋은 강아지가 쓰레기통을 못 뒤지게 해요',
    effect: '쓰레기통 뒤지기가 줄어요 (비글)',
  ),
  ShopItem(
    id: 'digbox',
    emoji: '📦',
    name: '땅파기 놀이 상자',
    price: 18000,
    desc: '담요를 파며 사냥 본능을 풀어요',
    effect: '화분·이불 파기가 줄어요 (닥스훈트)',
  ),
  ShopItem(
    id: 'chewtoy',
    emoji: '🦴',
    name: '튼튼한 밧줄 장난감',
    price: 12000,
    desc: '마음껏 물고 뜯어도 되는 장난감',
    effect: '인형 뜯기·가구 물어뜯기가 줄어요',
  ),
  ShopItem(
    id: 'gate',
    emoji: '🚧',
    name: '계단 안전문',
    price: 39000,
    desc: '허리가 긴 강아지가 계단을 오르지 않게 막아요',
    effect: '허리 다칠 일이 줄어요 (웰시코기·닥스훈트)',
  ),
  ShopItem(
    id: 'blind',
    emoji: '🪟',
    name: '창문 가림막',
    price: 9000,
    desc: '창문 아래쪽을 가려 바깥이 덜 보이게 해요 (창문이 있을 때 보여요)',
    effect: '창밖 보고 짖기가 줄어요 (슈나우저)',
  ),
  ShopItem(
    id: 'aircon',
    emoji: '❄️',
    name: '벽걸이 에어컨',
    price: 390000,
    desc: '여름에 시원하게! 더위에 약한 견종에게 꼭 필요해요',
    effect: '더위 위험이 줄어요 (프렌치 불도그·시츄·사모예드)',
  ),
  ShopItem(
    id: 'harness',
    emoji: '🦺',
    name: '하네스',
    price: 25000,
    desc: '목 대신 가슴으로 잡아 줘요',
    effect: '기관 허탈 기침·놓침·줄 끌기가 줄어요',
  ),
  ShopItem(
    id: 'doorlock',
    emoji: '🔐',
    name: '현관 이중 잠금',
    price: 30000,
    desc: '문이 열린 틈에 뛰쳐나가지 않게 해요',
    effect: '현관 탈출이 줄어요 (진돗개)',
  ),
  ShopItem(
    id: 'mint',
    emoji: '🟩',
    name: '민트 벽지',
    price: 30000,
    desc: '산뜻한 민트색',
    kind: ShopKind.wallpaper,
  ),
  ShopItem(
    id: 'pink',
    emoji: '🟪',
    name: '핑크 벽지',
    price: 30000,
    desc: '포근한 분홍색',
    kind: ShopKind.wallpaper,
  ),
  ShopItem(
    id: 'sky',
    emoji: '🟦',
    name: '하늘 벽지',
    price: 30000,
    desc: '맑은 하늘색',
    kind: ShopKind.wallpaper,
  ),
];

/// 기본 벽지 (처음부터 가지고 있음)
const defaultWallpaper = 'cream';

ShopItem? shopItemById(String id) {
  for (final i in shopItems) {
    if (i.id == id) return i;
  }
  return null;
}
