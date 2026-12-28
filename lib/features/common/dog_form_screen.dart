import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/models/dog.dart';
import '../../core/state/app_state.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/widgets.dart';

/// 반려견 등록·수정.
/// - `/dogs/new` 실제 반려견 등록
/// - 입양 전 가상 강아지는 `/match`(견종 찾기)에서 만들고, 여기서는 고치기만 해요
/// - `/dogs/:id/edit` 수정
class DogFormScreen extends StatefulWidget {
  const DogFormScreen(
      {super.key,
      this.dogId,
      this.virtual = false,
      this.firstAdoption = false});

  final String? dogId;
  final bool virtual;
  final bool firstAdoption;

  @override
  State<DogFormScreen> createState() => _DogFormScreenState();
}

class _DogFormScreenState extends State<DogFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _weight;
  late final TextEditingController _memo;
  Dog? _original;

  String? _breed;
  DogSize _size = DogSize.small;
  DogSex _sex = DogSex.male;
  DateTime? _birthday;
  DateTime? _adoptedAt;
  bool _neutered = false;
  String? _photo;
  late bool _virtual;
  bool _saving = false;

  bool get _isEdit => _original != null;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    _original = state.dogs.where((d) => d.id == widget.dogId).firstOrNull;
    final d = _original;
    _virtual = d?.isVirtual ?? widget.virtual;
    _name = TextEditingController(text: d?.name ?? '');
    _weight = TextEditingController(
        text: d?.weightKg == null ? '' : d!.weightKg!.toString());
    _memo = TextEditingController(text: d?.memo ?? '');
    if (d != null) {
      _breed = d.breed;
      _size = d.size;
      _sex = d.sex;
      _birthday = d.birthday;
      _adoptedAt = d.adoptedAt;
      _neutered = d.neutered;
      _photo = d.photoBase64;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _weight.dispose();
    _memo.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 600,
        maxHeight: 600,
        imageQuality: 75,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      setState(() => _photo = base64Encode(bytes));
    } catch (e) {
      if (!mounted) return;
      PetorialToast.show(context, '사진을 불러오지 못했어요', type: ToastType.error);
    }
  }

  void _photoSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_rounded),
              title: const Text('사진 찍기'),
              onTap: () {
                Navigator.pop(ctx);
                _pickPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('앨범에서 고르기'),
              onTap: () {
                Navigator.pop(ctx);
                _pickPhoto(ImageSource.gallery);
              },
            ),
            if (_photo != null)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded,
                    color: AppColors.error),
                title: const Text('사진 지우기',
                    style: TextStyle(color: AppColors.error)),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _photo = null);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<DateTime?> _pickDate(DateTime? initial) => showDatePicker(
        context: context,
        initialDate: initial ?? DateTime.now(),
        firstDate: DateTime(2000),
        lastDate: DateTime.now(),
      );

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final state = context.read<AppState>();
    final weight = double.tryParse(_weight.text.trim().replaceAll(',', '.'));
    final dog = Dog(
      id: _original?.id ?? '',
      name: _name.text.trim(),
      breed: _breed!,
      size: _size,
      sex: _sex,
      birthday: _birthday,
      adoptedAt: _virtual ? null : _adoptedAt,
      weightKg: weight,
      neutered: _neutered,
      photoBase64: _photo,
      memo: _memo.text.trim(),
      isVirtual: _virtual,
    );
    if (_isEdit) {
      await state.updateDog(dog);
    } else {
      final saved = await state.addDog(dog);
      await state.selectDog(saved.id);
    }
    if (!mounted) return;
    if (widget.firstAdoption) {
      context.go('/post/roadmap');
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go(state.mode?.homePath ?? '/');
    }
  }

  Future<void> _delete() async {
    final ok = await PetorialDialog.confirm(
      context,
      title: '${_original!.name} 정보를 지울까요?',
      message: '지운 정보는 되돌릴 수 없어요.',
      confirmLabel: '지우기',
      destructive: true,
    );
    if (!ok || !mounted) return;
    await context.read<AppState>().removeDog(_original!.id);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final title = _isEdit ? '반려견 정보 수정' : (_virtual ? '가상 강아지 만들기' : '반려견 등록');
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: widget.firstAdoption
            ? BackButton(onPressed: () => context.go('/mode'))
            : null,
        actions: [
          if (_isEdit)
            IconButton(
              tooltip: '지우기',
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline_rounded),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: AppSpacing.page.copyWith(top: 8, bottom: 24),
          children: [
            if (widget.firstAdoption) ...[
              ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Image.asset('assets/welcome/after.webp',
                      height: 146,
                      fit: BoxFit.cover,
                      alignment: const Alignment(0, -.5))),
              const SizedBox(height: 18),
              const Text('우리 강아지를 소개해 주세요',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16)
            ],
            Center(
              child: GestureDetector(
                onTap: _photoSheet,
                child: Stack(
                  children: [
                    DogAvatar(
                      photoBase64: _photo,
                      size: 112,
                      dog:
                          Dog(id: '', name: '', breed: '', isVirtual: _virtual),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: CircleAvatar(
                        radius: 18,
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        child: const Icon(Icons.photo_camera_rounded,
                            size: 18, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            FormFieldBlock(
              label: '이름',
              child: TextFormField(
                key: const ValueKey('dog-name'),
                controller: _name,
                maxLength: 10,
                decoration:
                    const InputDecoration(hintText: '예) 초코', counterText: ''),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? '이름을 입력해 주세요' : null,
              ),
            ),
            FormFieldBlock(
              label: '견종',
              child: DropdownButtonFormField<String>(
                key: const ValueKey('dog-breed'),
                value: _breed,
                hint: const Text('견종을 골라 주세요'),
                items: [
                  for (final b in {
                    ...commonBreeds.keys,
                    if (_breed != null) _breed!
                  })
                    DropdownMenuItem(value: b, child: Text(b)),
                ],
                // 체험 중인 강아지의 견종은 처음 고른 그대로예요
                onChanged: _virtual
                    ? null
                    : (v) => setState(() {
                          _breed = v;
                          _size = commonBreeds[v] ?? _size;
                        }),
                validator: (v) => v == null ? '견종을 골라 주세요' : null,
              ),
            ),
            FormFieldBlock(
              label: '크기',
              child: OptionChips<DogSize>(
                values: DogSize.values,
                selected: _size,
                labelOf: (v) => v.label,
                onSelected: (v) => setState(() => _size = v),
              ),
            ),
            FormFieldBlock(
              label: '성별',
              child: OptionChips<DogSex>(
                values: DogSex.values,
                selected: _sex,
                labelOf: (v) => v.label,
                onSelected: (v) => setState(() => _sex = v),
              ),
            ),
            FormFieldBlock(
              label: '생일',
              hint: _virtual ? '가상 강아지의 나이를 정해요' : '정확하지 않으면 대략적인 날짜도 괜찮아요',
              child: _DateField(
                value: _birthday,
                placeholder: '생일 고르기',
                onTap: () async {
                  final d = await _pickDate(_birthday);
                  if (d != null) setState(() => _birthday = d);
                },
              ),
            ),
            if (!_virtual)
              FormFieldBlock(
                label: '입양일',
                child: _DateField(
                  value: _adoptedAt,
                  placeholder: '입양일 고르기',
                  onTap: () async {
                    final d = await _pickDate(_adoptedAt);
                    if (d != null) setState(() => _adoptedAt = d);
                  },
                ),
              ),
            FormFieldBlock(
              label: '몸무게 (kg)',
              child: TextFormField(
                controller: _weight,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(hintText: '예) 4.2'),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return null;
                  final n = double.tryParse(v.trim().replaceAll(',', '.'));
                  if (n == null || n <= 0 || n > 120) return '숫자로 입력해 주세요';
                  return null;
                },
              ),
            ),
            PetorialSwitchTile(
              padding: EdgeInsets.zero,
              title: '중성화했어요',
              value: _neutered,
              onChanged: (v) => setState(() => _neutered = v),
            ),
            const SizedBox(height: 12),
            FormFieldBlock(
              label: '메모',
              child: TextFormField(
                controller: _memo,
                maxLines: 3,
                decoration:
                    const InputDecoration(hintText: '알레르기, 성격, 특이사항 등을 적어 두세요'),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        child: PetorialPrimaryButton(
          key: const ValueKey('dog-save'),
          label: _isEdit
              ? '저장'
              : widget.firstAdoption
                  ? '양육 로드맵 보기'
                  : '등록하기',
          loading: _saving,
          onPressed: _save,
        ),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField(
      {required this.value, required this.placeholder, required this.onTap});

  final DateTime? value;
  final String placeholder;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.button,
      child: InputDecorator(
        decoration: const InputDecoration(
            contentPadding:
                EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            suffixIcon: Icon(Icons.calendar_today_rounded, size: 20)),
        child: Text(
          value == null ? placeholder : Fmt.date(value!),
          style: TextStyle(
              color: value == null
                  ? AppColors.textSecondary
                  : AppColors.textPrimary),
        ),
      ),
    );
  }
}
