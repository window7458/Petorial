import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/widgets/widgets.dart';

/// 앱이 무엇을 저장하고 무엇을 밖으로 보내는지.
/// 밖으로 보내는 것이 늘거나 바뀌면 여기와 ios/Runner/Info.plist 문구도 같이 고쳐요.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  static const _items = [
    (
      '이 기기에만 저장해요',
      '닉네임, 반려견 정보와 사진, 우리 집 사진, 양육비 기록, 가상 강아지 기록은 이 기기에만 저장돼요. 회원가입이 없고, 저희가 모으는 서버도 없어요.'
    ),
    (
      '위치는 이렇게 써요',
      '가까운 동물병원을 찾을 때 허락을 받고 써요. 거리 계산은 기기 안에서 해요.\n\n위치를 허락했다면 우리 동네 날씨를 보여 주려고, 10km 정도로 뭉뚱그린 위치를 노르웨이 기상청(MET Norway, api.met.no)에 보내요. 이때 인터넷 주소(IP)가 그쪽 접속 기록에 남을 수 있어요. 이름 같은 다른 정보는 보내지 않아요. 허락하지 않으면 서울 날씨를 보여 줘요.'
    ),
    (
      '다른 앱이나 사이트로 나갈 때',
      '지도 보기를 누르면 카카오맵이 열리고, 고른 장소의 이름과 위치가 전달돼요. 그 뒤로는 그 서비스의 개인정보 처리방침을 따라요.'
    ),
    (
      '지우고 싶을 때',
      '설정의 "데이터 초기화"를 누르면 기록이 모두 지워져요. 위치 허락은 휴대폰 설정에서 언제든 끌 수 있어요.'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('개인정보 안내')),
      body: ListView(
        padding: AppSpacing.page.copyWith(top: 8, bottom: 32),
        children: [
          for (final (title, body) in _items) ...[
            SectionHeader(title),
            PetorialCard(
              child: Text(body,
                  style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.55,
                      color: AppColors.textPrimary)),
            ),
            const SizedBox(height: 20),
          ],
        ],
      ),
    );
  }
}
