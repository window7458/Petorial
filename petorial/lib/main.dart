import 'package:flutter/material.dart';
import 'features/tutorial/tutorial_shell.dart';

void main() => runApp(const PetorialApp());

class PetorialApp extends StatelessWidget {
  const PetorialApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: '펫토리얼',
    theme: ThemeData(
      useMaterial3: true,
      fontFamily: 'Pretendard',
      scaffoldBackgroundColor: const Color(0xFFFFF5E3),
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF696D39)),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFFFF5E3),
        surfaceTintColor: Colors.transparent,
      ),
    ),
    home: const TutorialShell(),
  );
}
