import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../data/local_store.dart';
import '../models/app_mode.dart';
import '../models/app_settings.dart';
import '../models/dog.dart';
import '../models/user_profile.dart';
import '../utils/id.dart';

/// 앱 공통 상태: 온보딩 여부, 모드, 사용자 정보, 반려견, 설정.
///
/// 화면에서는 `context.watch<AppState>()`로 읽고 메서드로만 바꿔요.
/// 바꾸면 바로 기기에 저장돼요.
class AppState extends ChangeNotifier {
  AppState(this._store) {
    _load();
  }

  final LocalStore _store;
  LocalStore get store => _store;

  /// 라우터 전용 신호. 온보딩·모드·프로필 유무가 바뀔 때만 울려요.
  /// (모든 변경마다 라우터가 다시 계산하면 열려 있는 입력 화면이 초기화돼요.)
  final routeSignal = ValueNotifier<String>('');

  bool _onboardingDone = false;
  AppMode? _mode;
  UserProfile? _profile;
  List<Dog> _dogs = [];
  String? _activeDogId;
  AppSettings _settings = const AppSettings();

  bool get onboardingDone => _onboardingDone;
  AppMode? get mode => _mode;
  UserProfile? get profile => _profile;
  List<Dog> get dogs => List.unmodifiable(_dogs);
  AppSettings get settings => _settings;

  /// 첫 진입에 필요한 단계가 끝났는지 (온보딩 → 모드 선택 → 프로필)
  bool get isSetupComplete =>
      _onboardingDone && _mode != null && _profile != null;

  /// 지금 보고 있는 반려견. 없으면 모드에 맞는 첫 번째 강아지.
  Dog? get activeDog {
    final byId = _dogs.where((d) => d.id == _activeDogId).firstOrNull;
    if (byId != null) return byId;
    final wantVirtual = _mode == AppMode.preAdoption;
    return _dogs.where((d) => d.isVirtual == wantVirtual).firstOrNull ??
        _dogs.firstOrNull;
  }

  String get adoptionEntry =>
      realDogs.isEmpty ? '/dogs/new?first=1' : '/post/roadmap';

  List<Dog> get realDogs => _dogs.where((d) => !d.isVirtual).toList();
  List<Dog> get virtualDogs => _dogs.where((d) => d.isVirtual).toList();

  @override
  void notifyListeners() {
    super.notifyListeners();
    routeSignal.value = '$_onboardingDone|${_mode?.name}|${_profile != null}';
  }

  @override
  void dispose() {
    routeSignal.dispose();
    super.dispose();
  }

  void _load() {
    _onboardingDone = _store.getString(StoreKeys.onboardingDone) == 'true';
    _mode = AppMode.fromName(_store.getString(StoreKeys.mode));
    final p = _store.getJson(StoreKeys.profile);
    _profile = p == null ? null : UserProfile.fromJson(p);
    _dogs = _store.getJsonList(StoreKeys.dogs).map(Dog.fromJson).toList();
    _activeDogId = _store.getString(StoreKeys.activeDogId);
    final s = _store.getJson(StoreKeys.settings);
    _settings = s == null ? const AppSettings() : AppSettings.fromJson(s);
    routeSignal.value = '$_onboardingDone|${_mode?.name}|${_profile != null}';
  }

  // ---------- 진입 흐름 ----------

  Future<void> completeOnboarding() async {
    _onboardingDone = true;
    notifyListeners();
    await _store.setString(StoreKeys.onboardingDone, 'true');
  }

  Future<void> setMode(AppMode mode) async {
    _mode = mode;
    // 모드에 맞지 않는 강아지를 보고 있었으면 맞는 강아지로 바꿔요.
    final current = activeDog;
    if (current != null && current.isVirtual != (mode == AppMode.preAdoption)) {
      final match = _dogs
          .where((d) => d.isVirtual == (mode == AppMode.preAdoption))
          .firstOrNull;
      _activeDogId = match?.id ?? _activeDogId;
    }
    notifyListeners();
    await _store.setString(StoreKeys.mode, mode.name);
    if (_activeDogId != null) {
      await _store.setString(StoreKeys.activeDogId, _activeDogId!);
    }
  }

  Future<void> saveProfile(UserProfile profile) async {
    _profile = profile;
    notifyListeners();
    await _store.setJson(StoreKeys.profile, profile.toJson());
  }

  // ---------- 반려견 ----------

  /// 새 반려견을 추가하고 저장된 객체를 돌려줘요 (id가 채워져 있어요).
  Future<Dog> addDog(Dog draft) async {
    final dog = draft.id.isEmpty
        ? Dog.fromJson({...draft.toJson(), 'id': newId('dog')})
        : draft;
    _dogs = [..._dogs, dog];
    _activeDogId ??= dog.id;
    if (activeDog?.id != dog.id &&
        dog.isVirtual == (_mode == AppMode.preAdoption)) {
      _activeDogId = dog.id;
    }
    notifyListeners();
    await _saveDogs();
    return dog;
  }

  Future<void> updateDog(Dog dog) async {
    _dogs = [for (final d in _dogs) d.id == dog.id ? dog : d];
    notifyListeners();
    await _saveDogs();
  }

  Future<void> removeDog(String id) async {
    _dogs = _dogs.where((d) => d.id != id).toList();
    if (_activeDogId == id) _activeDogId = null;
    notifyListeners();
    await _saveDogs();
  }

  Future<void> selectDog(String id) async {
    _activeDogId = id;
    notifyListeners();
    await _store.setString(StoreKeys.activeDogId, id);
  }

  /// 입양 전 → 입양 후 "실전으로 넘어가기".
  /// 가상 강아지 프로필을 실제 반려견으로 복사하고 입양 후 모드로 바꿔요.
  /// 가상 강아지는 체험 기록으로 남겨 둬요.
  Future<Dog> graduateToRealDog(Dog virtualDog,
      {String? realName, DateTime? adoptedAt}) async {
    final real = await addDog(Dog.fromJson({
      ...virtualDog.toJson(),
      'id': '',
      'name': realName ?? virtualDog.name,
      'isVirtual': false,
      'adoptedAt': (adoptedAt ?? DateTime.now()).toIso8601String(),
    }));
    _activeDogId = real.id;
    await setMode(AppMode.postAdoption);
    await _store.setString(StoreKeys.activeDogId, real.id);
    return real;
  }

  Future<void> _saveDogs() async {
    await _store.setJson(StoreKeys.dogs, _dogs.map((d) => d.toJson()).toList());
    if (_activeDogId != null) {
      await _store.setString(StoreKeys.activeDogId, _activeDogId!);
    } else {
      await _store.remove(StoreKeys.activeDogId);
    }
  }

  // ---------- 설정 ----------

  Future<void> updateSettings(AppSettings settings) async {
    _settings = settings;
    notifyListeners();
    await _store.setJson(StoreKeys.settings, settings.toJson());
  }

  // ---------- 데이터 관리 ----------

  /// 저장된 앱 데이터를 JSON 문자열로 내보내요 (백업·디버깅용).
  /// 사진은 용량이 커서 뺄 수 있어요.
  String exportData({bool includePhotos = false}) {
    final out = <String, Object?>{};
    for (final k in _store.keys) {
      final raw = _store.getString(k);
      Object? value = raw;
      try {
        value = raw == null ? null : jsonDecode(raw);
      } catch (_) {}
      if (!includePhotos && k == StoreKeys.dogs && value is List) {
        value = [
          for (final d in value)
            if (d is Map) ({...d}..remove('photoBase64')) else d
        ];
      }
      out[k] = value;
    }
    return const JsonEncoder.withIndent('  ').convert({
      'app': 'petory',
      'exportedAt': DateTime.now().toIso8601String(),
      'data': out,
    });
  }

  /// 모든 앱 데이터를 지우고 처음 상태로 돌아가요.
  Future<void> resetAll() async {
    await _store.clear();
    _load();
    notifyListeners();
  }
}
