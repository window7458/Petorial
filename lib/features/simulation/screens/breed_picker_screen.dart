import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../controller/sim_controller.dart';
import '../data/breed_profiles.dart';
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
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(context).size.height * 0.4,
                    ),
                    child: SingleChildScrollView(child: _BreedInfo(b: b)),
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

/// 견종 카드 아래 정보: 능력치 7가지, 말썽·건강, 정답·오답
class _BreedInfo extends StatelessWidget {
  const _BreedInfo({required this.b});
  final Breed b;

  @override
  Widget build(BuildContext context) {
    final p = profileOf(b.id);
    final mix = b.id == 'mix';
    const small = TextStyle(fontSize: 12.5, height: 1.45);
    Widget head(String t) => Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 2),
      child: Text(t, style: AppTheme.display(14, color: PetColors.brown)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var i = 0; i < traitNames.length; i++)
              _Chip(
                '${traitNames[i].$1} ${traitNames[i].$2} '
                '${mix ? '?' : '${'●' * p.traits.values[i]}${'○' * (5 - p.traits.values[i])}'}',
              ),
            _Chip('🍖 사료 1회 ${formatWon(b.mealCost)}'),
            _Chip('✂️ 미용 ${formatWon(b.salonCost)}'),
          ],
        ),
        const SizedBox(height: 8),
        Text(b.note, style: const TextStyle(fontSize: 13, height: 1.45)),
        if (p.special != null) ...[
          const SizedBox(height: 4),
          Text(
            '✨ ${p.special}',
            style: small.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
        head('😈 이런 말썽을 부려요'),
        Text(p.mischief, style: small),
        head('🏥 조심할 건강 문제'),
        Text(p.health, style: small),
        head('✅ 이렇게 키워요'),
        for (final g in p.good) Text('· $g', style: small),
        head('❌ 이건 피해요'),
        for (final x in p.bad) Text('· $x', style: small),
        const SizedBox(height: 6),
        const Text(
          '※ 능력치는 게임용으로 정한 값이에요. 같은 견종이라도 성격·건강은 아이마다 달라요. 🎓 훈련은 높을수록 쉽게 배우고, 🥺 외로움은 높을수록 혼자 있기 힘들어해요.',
          style: TextStyle(fontSize: 11, color: Colors.black45),
        ),
      ],
    );
  }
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
