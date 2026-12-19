import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// 펫토리얼 기본 색. (공통 디자인 시스템은 B영역에서 확정 예정 — 임시값)
class PetColors {
  static const orange = Color(0xFFF59E3B);
  static const orangeDeep = Color(0xFFE07B1A);
  static const cream = Color(0xFFFFF6E9);
  static const brown = Color(0xFF4A3426);
  static const purple = Color(0xFF8B6CF0);
  static const mint = Color(0xFF4CC3A5);
  static const pink = Color(0xFFFF6F91);

  /// 게임 HUD 패널 (반투명 어두운 남색)
  static const hud = Color(0xE0221B2E);
  static const hudLine = Color(0x33FFFFFF);
}

class AppTheme {
  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: PetColors.orange,
        surface: PetColors.cream,
      ),
      scaffoldBackgroundColor: PetColors.cream,
    );
    return base.copyWith(
      textTheme: GoogleFonts.notoSansKrTextTheme(base.textTheme)
          .apply(bodyColor: PetColors.brown, displayColor: PetColors.brown),
      appBarTheme: AppBarTheme(
        backgroundColor: PetColors.cream,
        foregroundColor: PetColors.brown,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: display(20, color: PetColors.brown),
      ),
    );
  }

  /// 게임 느낌 제목용 둥근 글꼴
  static TextStyle display(
    double size, {
    Color color = Colors.white,
    FontWeight? weight,
  }) => GoogleFonts.jua(
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: 1.15,
  );
}
