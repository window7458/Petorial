import 'package:material_ui/material_ui.dart';

import '../controller/sim_controller.dart';
import '../util/format.dart';

/// 돌봄 기록 (최근 순)
class CareLogScreen extends StatelessWidget {
  const CareLogScreen({super.key, required this.c});
  final SimController c;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('돌봄 기록')),
      body: ListenableBuilder(
        listenable: c,
        builder: (context, _) {
          final log = c.s.log.reversed.toList();
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: log.length,
            separatorBuilder: (_, _) => const SizedBox(height: 6),
            itemBuilder: (context, i) {
              final e = log[i];
              return Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: ListTile(
                  leading: Text(e.emoji, style: const TextStyle(fontSize: 22)),
                  title: Text(
                    e.text,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(formatDateTime(e.at)),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
