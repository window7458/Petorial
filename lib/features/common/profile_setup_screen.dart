import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_spacing.dart';
import '../../core/models/app_mode.dart';
import '../../core/models/user_profile.dart';
import '../../core/state/app_state.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/widgets.dart';

/// 프로필 설정 (사용자 기본 정보). 첫 진입과 "프로필 수정"에서 같이 써요.
class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key, this.editing = false});

  final bool editing;

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nickname;
  late UserProfile _p;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _p = context.read<AppState>().profile ?? const UserProfile(nickname: '');
    _nickname = TextEditingController(text: _p.nickname);
  }

  @override
  void dispose() {
    _nickname.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final state = context.read<AppState>();
    await state.saveProfile(_p.copyWith(nickname: _nickname.text.trim()));
    if (!mounted) return;
    if (widget.editing && context.canPop()) {
      context.pop();
    } else {
      context.go(state.mode == AppMode.postAdoption
          ? state.adoptionEntry
          : AppMode.preAdoption.homePath);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mode = context.watch<AppState>().mode;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.editing ? '프로필 수정' : '기본 정보 입력'),
        leading: !widget.editing
            ? BackButton(onPressed: () => context.go('/mode'))
            : null,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: AppSpacing.page.copyWith(top: 8, bottom: 24),
          children: [
            if (!widget.editing) ...[
              Text(
                mode == AppMode.postAdoption
                    ? '보호자님에 대해 알려 주세요.\n생활에 맞춘 가이드를 드릴게요.'
                    : '생활 패턴을 알려 주세요.\n나와 잘 맞는 견종과 체험을 준비할게요.',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 24),
            ],
            FormFieldBlock(
              label: '닉네임',
              child: TextFormField(
                key: const ValueKey('nickname'),
                controller: _nickname,
                maxLength: 12,
                decoration: const InputDecoration(
                    hintText: '예) 초코 보호자', counterText: ''),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? '닉네임을 입력해 주세요' : null,
              ),
            ),
            FormFieldBlock(
              label: '주거 형태',
              child: OptionChips<HousingType>(
                values: HousingType.values,
                selected: _p.housing,
                labelOf: (v) => v.label,
                onSelected: (v) => setState(() => _p = _p.copyWith(housing: v)),
              ),
            ),
            FormFieldBlock(
              label: '하루에 집을 비우는 시간',
              hint: '출근·등교 등으로 강아지 혼자 있는 시간이에요',
              child: OptionChips<AwayHours>(
                values: AwayHours.values,
                selected: _p.awayHours,
                labelOf: (v) => v.label,
                onSelected: (v) =>
                    setState(() => _p = _p.copyWith(awayHours: v)),
              ),
            ),
            FormFieldBlock(
              label: '평소 활동량',
              child: OptionChips<ActivityLevel>(
                values: ActivityLevel.values,
                selected: _p.activity,
                labelOf: (v) => v.label,
                onSelected: (v) =>
                    setState(() => _p = _p.copyWith(activity: v)),
              ),
            ),
            FormFieldBlock(
              label: '반려 경험',
              child: OptionChips<PetExperience>(
                values: PetExperience.values,
                selected: _p.experience,
                labelOf: (v) => v.label,
                onSelected: (v) =>
                    setState(() => _p = _p.copyWith(experience: v)),
              ),
            ),
            FormFieldBlock(
              label: '생활 시간',
              hint: '실제 시간 알림이 이 시간에 맞춰 와요',
              child: Row(
                children: [
                  Expanded(
                    child: _HourPicker(
                      label: '기상',
                      hour: _p.wakeUpHour,
                      onChanged: (h) =>
                          setState(() => _p = _p.copyWith(wakeUpHour: h)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _HourPicker(
                      label: '취침',
                      hour: _p.sleepHour,
                      onChanged: (h) =>
                          setState(() => _p = _p.copyWith(sleepHour: h)),
                    ),
                  ),
                ],
              ),
            ),
            FormFieldBlock(
              label: '함께 사는 사람',
              child: Row(
                children: [
                  IconButton.outlined(
                    onPressed: _p.householdSize > 1
                        ? () => setState(() => _p =
                            _p.copyWith(householdSize: _p.householdSize - 1))
                        : null,
                    icon: const Icon(Icons.remove),
                  ),
                  SizedBox(
                    width: 64,
                    child: Text('${_p.householdSize}명',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium),
                  ),
                  IconButton.outlined(
                    onPressed: _p.householdSize < 10
                        ? () => setState(() => _p =
                            _p.copyWith(householdSize: _p.householdSize + 1))
                        : null,
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        child: PetorialPrimaryButton(
          key: const ValueKey('profile-save'),
          label: widget.editing ? '저장' : '완료',
          loading: _saving,
          onPressed: _save,
        ),
      ),
    );
  }
}

class _HourPicker extends StatelessWidget {
  const _HourPicker(
      {required this.label, required this.hour, required this.onChanged});

  final String label;
  final int hour;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<int>(
      value: hour,
      decoration: InputDecoration(labelText: label),
      items: [
        for (var h = 0; h < 24; h++)
          DropdownMenuItem(value: h, child: Text(Fmt.hour(h))),
      ],
      onChanged: (v) => v == null ? null : onChanged(v),
    );
  }
}
