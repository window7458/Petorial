enum DogSex {
  male('남아'),
  female('여아');

  const DogSex(this.label);
  final String label;
}

enum DogSize {
  small('소형견'),
  medium('중형견'),
  large('대형견');

  const DogSize(this.label);
  final String label;
}

/// 반려견 정보.
///
/// [isVirtual]이 true면 입양 전 시뮬레이션의 가상 강아지예요.
/// "실전으로 넘어가기"를 하면 같은 프로필을 실제 반려견으로 이어 써요.
class Dog {
  const Dog({
    required this.id,
    required this.name,
    required this.breed,
    this.size = DogSize.small,
    this.sex = DogSex.male,
    this.birthday,
    this.adoptedAt,
    this.weightKg,
    this.neutered = false,
    this.photoBase64,
    this.memo = '',
    this.isVirtual = false,
  });

  final String id;
  final String name;
  final String breed;
  final DogSize size;
  final DogSex sex;
  final DateTime? birthday;
  final DateTime? adoptedAt;
  final double? weightKg;
  final bool neutered;

  /// 사진 (JPEG를 줄여서 base64로 저장). Firebase로 옮기면 Storage URL로 바꿔요.
  final String? photoBase64;
  final String memo;
  final bool isVirtual;

  /// 나이 (개월 수). 생일이 없으면 null.
  int? ageInMonths([DateTime? now]) {
    final b = birthday;
    if (b == null) return null;
    final n = now ?? DateTime.now();
    var months = (n.year - b.year) * 12 + n.month - b.month;
    if (n.day < b.day) months -= 1;
    return months < 0 ? 0 : months;
  }

  /// "2살 3개월", "5개월" 같은 표시용 문자열
  String get ageLabel {
    final m = ageInMonths();
    if (m == null) return '나이 모름';
    if (m < 12) return '$m개월';
    final y = m ~/ 12, r = m % 12;
    return r == 0 ? '$y살' : '$y살 $r개월';
  }

  /// 생애 주기: 퍼피(1살 미만) · 성견 · 노령견(소형 10살, 중형 8살, 대형 7살 이상)
  String get lifeStage {
    final m = ageInMonths();
    if (m == null) return '알 수 없음';
    if (m < 12) return '퍼피';
    final seniorYears = switch (size) {
      DogSize.small => 10,
      DogSize.medium => 8,
      DogSize.large => 7,
    };
    return m >= seniorYears * 12 ? '노령견' : '성견';
  }

  Dog copyWith({
    String? name,
    String? breed,
    DogSize? size,
    DogSex? sex,
    DateTime? birthday,
    DateTime? adoptedAt,
    double? weightKg,
    bool? neutered,
    String? photoBase64,
    String? memo,
    bool? isVirtual,
    bool clearPhoto = false,
  }) =>
      Dog(
        id: id,
        name: name ?? this.name,
        breed: breed ?? this.breed,
        size: size ?? this.size,
        sex: sex ?? this.sex,
        birthday: birthday ?? this.birthday,
        adoptedAt: adoptedAt ?? this.adoptedAt,
        weightKg: weightKg ?? this.weightKg,
        neutered: neutered ?? this.neutered,
        photoBase64: clearPhoto ? null : (photoBase64 ?? this.photoBase64),
        memo: memo ?? this.memo,
        isVirtual: isVirtual ?? this.isVirtual,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'breed': breed,
        'size': size.name,
        'sex': sex.name,
        'birthday': birthday?.toIso8601String(),
        'adoptedAt': adoptedAt?.toIso8601String(),
        'weightKg': weightKg,
        'neutered': neutered,
        'photoBase64': photoBase64,
        'memo': memo,
        'isVirtual': isVirtual,
      };

  factory Dog.fromJson(Map<String, dynamic> j) => Dog(
        id: j['id'] as String,
        name: j['name'] as String? ?? '',
        breed: j['breed'] as String? ?? '',
        size: DogSize.values.firstWhere((e) => e.name == j['size'],
            orElse: () => DogSize.small),
        sex: DogSex.values.firstWhere((e) => e.name == j['sex'],
            orElse: () => DogSex.male),
        birthday: _date(j['birthday']),
        adoptedAt: _date(j['adoptedAt']),
        weightKg: (j['weightKg'] as num?)?.toDouble(),
        neutered: j['neutered'] as bool? ?? false,
        photoBase64: j['photoBase64'] as String?,
        memo: j['memo'] as String? ?? '',
        isVirtual: j['isVirtual'] as bool? ?? false,
      );
}

DateTime? _date(Object? v) => v is String ? DateTime.tryParse(v) : null;

/// 견종 선택지: 이름 → (크기, 3D 견종 id). id가 있으면 `assets/breeds/<id>.webp` 사진도 있어요.
const _breedTable = <String, (DogSize, String?)>{
  '말티즈': (DogSize.small, 'maltese'),
  '토이 푸들': (DogSize.small, 'poodle'),
  '포메라니안': (DogSize.small, 'pomeranian'),
  '치와와': (DogSize.small, 'chihuahua'),
  '시츄': (DogSize.small, 'shihtzu'),
  '비숑 프리제': (DogSize.small, 'bichon'),
  '요크셔 테리어': (DogSize.small, 'yorkie'),
  '닥스훈트': (DogSize.small, 'dachshund'),
  '미니어처 슈나우저': (DogSize.small, 'schnauzer'),
  '일본 스피츠': (DogSize.small, 'spitz'),
  '웰시코기': (DogSize.medium, 'corgi'),
  '프렌치 불도그': (DogSize.medium, 'frenchie'),
  '시바견': (DogSize.medium, 'shiba'),
  '비글': (DogSize.medium, 'beagle'),
  '보더 콜리': (DogSize.medium, 'bordercollie'),
  '진돗개': (DogSize.medium, 'jindo'),
  '골든 리트리버': (DogSize.large, 'golden'),
  '래브라도 리트리버': (DogSize.large, 'labrador'),
  '사모예드': (DogSize.large, 'samoyed'),
  '믹스견 (보호소)': (DogSize.medium, 'mix'),
  '믹스견': (DogSize.medium, 'mix'),
  '기타': (DogSize.medium, null),
};

final commonBreeds = <String, DogSize>{
  for (final e in _breedTable.entries)
    if (e.key != '믹스견 (보호소)') e.key: e.value.$1
};

DogSize sizeOfBreed(String name) => _breedTable[name]?.$1 ?? DogSize.medium;

/// 견종 이름 → 3D 견종 id (없으면 null)
String? breedIdOf(String name) => _breedTable[name]?.$2;

String? breedPhotoOf(String name) {
  final id = breedIdOf(name);
  return id == null ? null : 'assets/breeds/$id.webp';
}
