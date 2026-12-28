import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../controller/sim_controller.dart';
import '../data/shop_items.dart';
import '../models/expense.dart';
import '../util/josa.dart';
import 'room_photo_screen.dart';

/// 집 꾸미기 상점: 가구·소품·벽지를 사고, 방에 놓거나 치우기
class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key, required this.c});
  final SimController c;

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  SimController get c => widget.c;
  ShopKind _kind = ShopKind.furniture;

  static const _wallColors = {
    'cream': Color(0xFFF2E4CF),
    'mint': Color(0xFFDCEFE6),
    'pink': Color(0xFFF8E1E4),
    'sky': Color(0xFFDFEAF7),
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('집 꾸미기')),
      body: ListenableBuilder(
        listenable: c,
        builder: (context, _) {
          final furniture = shopItems
              .where((i) => i.kind == ShopKind.furniture)
              .toList();
          final walls = shopItems
              .where((i) => i.kind == ShopKind.wallpaper)
              .toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: AppTheme.card,
                child: Row(
                  children: [
                    const PetorialIconBox(Icons.account_balance_wallet_outlined),
                    const SizedBox(width: 10),
                    const Text(
                      '남은 예산',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const Spacer(),
                    Text(
                      formatWon(c.s.wallet),
                      style: AppTheme.display(20, color: PetColors.brown),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  '산 물건은 지출(집 꾸미기)로 기록돼요. ✨ 표시가 있는 물건은 강아지 생활에도 도움이 돼요.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              PetorialCard(
                padding: EdgeInsets.zero,
                child: MenuTile(
                  icon: Icons.add_a_photo_outlined,
                  title: '우리 집 사진으로 꾸미기',
                  subtitle: c.room == null
                      ? '내 방에서 강아지와 지내 봐요'
                      : '지금 우리 집이에요. 사진 방에서는 산 가구가 안 보여요',
                  onTap: () => RoomPhotoScreen.open(context, c),
                ),
              ),
              const SizedBox(height: 16),
              PetorialSegmented<ShopKind>(
                values: const [ShopKind.furniture, ShopKind.wallpaper],
                selected: _kind,
                labelOf: (k) => k == ShopKind.furniture ? '가구·소품' : '벽지',
                onChanged: (k) => setState(() => _kind = k),
              ),
              const SizedBox(height: 14),
              if (_kind == ShopKind.furniture)
                for (final item in furniture) _ItemCard(c: c, item: item)
              else
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _WallCard(
                    c: c,
                    id: defaultWallpaper,
                    name: '크림 (기본)',
                    price: 0,
                    color: _wallColors['cream']!,
                  ),
                  for (final w in walls)
                    _WallCard(
                      c: c,
                      id: w.id,
                      name: w.name,
                      price: w.price,
                      color: _wallColors[w.id]!,
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.c, required this.item});
  final SimController c;
  final ShopItem item;

  @override
  Widget build(BuildContext context) {
    final owned = c.owns(item.id);
    final placed = c.hasDecor(item.id);
    final afford = c.s.wallet >= item.price;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: placed ? PetColors.orange : AppColors.border,
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: PetColors.tile,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(item.emoji, style: const TextStyle(fontSize: 28)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        item.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    if (item.effect != null)
                      const Text(' ✨', style: TextStyle(fontSize: 13)),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  item.desc,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                    height: 1.35,
                  ),
                ),
                if (item.effect != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    item.effect!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: PetColors.orangeDeep,
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (!owned)
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: afford ? PetColors.orange : Colors.black26,
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () {
                if (c.buy(item)) {
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        content: Text(
                          '${item.emoji} ${josa(item.name, '을', '를')} 방에 놓았어요!',
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                } else {
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      const SnackBar(
                        content: Text('예산이 부족해요 💸'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                }
              },
              child: Text(
                formatWon(item.price),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                ),
              ),
            )
          else
            Column(
              children: [
                PetorialSwitch(
                  value: placed,
                  label: '${item.name} 방에 놓기',
                  onChanged: (_) => c.togglePlace(item.id),
                ),
                Text(
                  placed ? '배치됨' : '보관 중',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _WallCard extends StatelessWidget {
  const _WallCard({
    required this.c,
    required this.id,
    required this.name,
    required this.price,
    required this.color,
  });
  final SimController c;
  final String id;
  final String name;
  final int price;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final owned = c.owns(id);
    final using = c.s.wallpaper == id;
    return SizedBox(
      width: 150,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            if (owned) {
              c.applyWallpaper(id);
            } else {
              final item = shopItemById(id);
              if (item != null && !c.buy(item)) {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(
                      content: Text('예산이 부족해요 💸'),
                      duration: Duration(seconds: 2),
                    ),
                  );
              }
            }
          },
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: using ? PetColors.orange : AppColors.border,
                width: 1.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 54,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                Text(
                  using ? '사용 중' : (owned ? '탭해서 바꾸기' : formatWon(price)),
                  style: TextStyle(
                    fontSize: 12,
                    color: using ? PetColors.orangeDeep : Colors.black54,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
