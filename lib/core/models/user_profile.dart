/// 주거 형태
enum HousingType {
  apartment('아파트'),
  villa('빌라·오피스텔'),
  house('단독주택'),
  other('기타');

  const HousingType(this.label);
  final String label;
}

/// 하루 중 집을 비우는 시간
enum AwayHours {
  under4('4시간 미만'),
  from4to8('4~8시간'),
  over8('8시간 이상');

  const AwayHours(this.label);
  final String label;
}

/// 평소 활동량
enum ActivityLevel {
  low('적음'),
  medium('보통'),
  high('많음');

  const ActivityLevel(this.label);
  final String label;
}

/// 반려 경험
enum PetExperience {
  none('처음이에요'),
  some('키워 본 적 있어요'),
  current('지금 키우고 있어요');

  const PetExperience(this.label);
  final String label;
}

/// 사용자 기본 정보. 견종 매칭(A)과 맞춤 가이드(C)가 같이 읽어요.
class UserProfile {
  const UserProfile({
    required this.nickname,
    this.housing = HousingType.apartment,
    this.awayHours = AwayHours.from4to8,
    this.activity = ActivityLevel.medium,
    this.experience = PetExperience.none,
    this.wakeUpHour = 7,
    this.sleepHour = 23,
    this.householdSize = 1,
  });

  final String nickname;
  final HousingType housing;
  final AwayHours awayHours;
  final ActivityLevel activity;
  final PetExperience experience;

  /// 기상·취침 시각 (0~23). 실제 시간 알림의 기준이 돼요.
  final int wakeUpHour;
  final int sleepHour;

  /// 함께 사는 사람 수 (가족 공동 육아에 써요)
  final int householdSize;

  UserProfile copyWith({
    String? nickname,
    HousingType? housing,
    AwayHours? awayHours,
    ActivityLevel? activity,
    PetExperience? experience,
    int? wakeUpHour,
    int? sleepHour,
    int? householdSize,
  }) =>
      UserProfile(
        nickname: nickname ?? this.nickname,
        housing: housing ?? this.housing,
        awayHours: awayHours ?? this.awayHours,
        activity: activity ?? this.activity,
        experience: experience ?? this.experience,
        wakeUpHour: wakeUpHour ?? this.wakeUpHour,
        sleepHour: sleepHour ?? this.sleepHour,
        householdSize: householdSize ?? this.householdSize,
      );

  Map<String, dynamic> toJson() => {
        'nickname': nickname,
        'housing': housing.name,
        'awayHours': awayHours.name,
        'activity': activity.name,
        'experience': experience.name,
        'wakeUpHour': wakeUpHour,
        'sleepHour': sleepHour,
        'householdSize': householdSize,
      };

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
        nickname: j['nickname'] as String? ?? '',
        housing: _byName(HousingType.values, j['housing'], HousingType.apartment),
        awayHours: _byName(AwayHours.values, j['awayHours'], AwayHours.from4to8),
        activity: _byName(ActivityLevel.values, j['activity'], ActivityLevel.medium),
        experience:
            _byName(PetExperience.values, j['experience'], PetExperience.none),
        wakeUpHour: j['wakeUpHour'] as int? ?? 7,
        sleepHour: j['sleepHour'] as int? ?? 23,
        householdSize: j['householdSize'] as int? ?? 1,
      );
}

T _byName<T extends Enum>(List<T> values, Object? name, T fallback) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return fallback;
}
