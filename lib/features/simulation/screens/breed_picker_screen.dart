import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../controller/sim_controller.dart';
import '../data/breeds.dart';
import '../models/expense.dart';

/// 견종 고르기: 크기·털 빠짐·미용·활동량·비용을 비교하고 선택
class BreedPickerScreen extends StatefulWidget {
  const BreedPickerScreen({super.key, required this.c, this.firstTime = false});
  final SimController c;
  final bool firstTime;

  @override
  State<BreedPickerScreen> createState() => _BreedPickerScreenState();
}

class _BreedPickerScreenState extends State<BreedPickerScreen> {
  late String _sel = widget.c.s.breedId;

  @override
  Widget build(BuildContext context) {
    final b = breedById(_sel);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.firstTime ? '어떤 강아지를 키워 볼까요?' : '견종 바꾸기'),
        automaticallyImplyLeading: !widget.firstTime,
      ),
      body: Column(
        children: [
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 170,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.95,
              ),
              itemCount: breeds.length,
              itemBuilder: (context, i) {
                final x = breeds[i];
                final on = x.id == _sel;
                return Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () => setState(() => _sel = x.id),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: on ? PetColors.orange : Colors.transparent,
                          width: 3,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 62,
                            height: 62,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: x.color,
                              border: Border.all(color: Colors.black12),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x22000000),
                                  blurRadius: 8,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              '🐶',
                              style: TextStyle(fontSize: 30),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            x.name,
                            textAlign: TextAlign.center,
                            style: AppTheme.display(15, color: PetColors.brown),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${x.size} · ${x.weight}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.black54,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          // 선택한 견종 정보
          Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Text(
                        b.name,
                        style: AppTheme.display(20, color: PetColors.brown),
                      ),
                      if (b.shelter) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDDF5E6),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            '입양 추천 💚',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _Trait('털 빠짐', b.shedding),
                      _Trait('미용 필요', b.grooming),
                      _Trait('활동량', b.activity),
                      _Chip('🍖 사료 1회 ${formatWon(b.mealCost)}'),
                      _Chip('✂️ 미용 ${formatWon(b.salonCost)}'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    b.note,
                    style: const TextStyle(fontSize: 13, height: 1.45),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '※ 일반적인 경향이에요. 같은 견종이라도 성격·건강은 아이마다 달라요.',
                    style: TextStyle(fontSize: 11, color: Colors.black45),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: PetColors.orange,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () {
                        widget.c.setBreed(b.id);
                        Navigator.pop(context);
                      },
                      child: Text(
                        '${b.name}${widget.firstTime ? ' 키워 보기' : '로 바꾸기'}',
                        style: AppTheme.display(17),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Trait extends StatelessWidget {
  const _Trait(this.label, this.level);
  final String label;
  final int level;
  @override
  Widget build(BuildContext context) =>
      _Chip('$label ${'●' * level}${'○' * (3 - level)}');
}

class _Chip extends StatelessWidget {
  const _Chip(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: PetColors.cream,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      text,
      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
    ),
  );
}
