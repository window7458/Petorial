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
