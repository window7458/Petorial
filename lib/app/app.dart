import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../features/simulation/simulation.dart';

/// 앱 진입점. 스플래시·온보딩·모드 선택(B영역)이 붙기 전까지는
/// 입양 전 시뮬레이션(A영역) 화면으로 바로 들어감.
class PetorialApp extends StatelessWidget {
  const PetorialApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '펫토리얼',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const SimulationHomeScreen(),
    );
  }
}
