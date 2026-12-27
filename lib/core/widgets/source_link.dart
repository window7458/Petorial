import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/theme/app_colors.dart';
import 'petorial_toast.dart';

/// 전화·지도·출처 링크 열기. 못 열면 안내만 해요.
Future<void> openLink(BuildContext context, String url) async {
  var ok = false;
  try {
    ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok && context.mounted) {
    PetorialToast.show(context, '열지 못했어요. 잠시 후 다시 시도해 주세요',
        type: ToastType.error);
  }
}

/// 작은 출처 표시. 누르면 원문이 열려요.
class SourceLink extends StatelessWidget {
  const SourceLink(this.title, this.url, {super.key});
  final String title;
  final String url;

  @override
  Widget build(BuildContext context) {
    final link = url.startsWith('http');
    return InkWell(
      onTap: link ? () => openLink(context, url) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(
          '출처: $title',
          style: TextStyle(
            fontSize: 12,
            height: 1.4,
            color: link ? AppColors.primaryDark : AppColors.textSecondary,
            decoration: link ? TextDecoration.underline : null,
          ),
        ),
      ),
    );
  }
}

/// 앞에 점이 붙은 글 목록
class BulletList extends StatelessWidget {
  const BulletList(this.items, {super.key, this.color = AppColors.primary});
  final List<String> items;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final t in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 8, right: 10),
                    child: CircleAvatar(radius: 2.5, backgroundColor: color),
                  ),
                  Expanded(
                    child:
                        Text(t, style: Theme.of(context).textTheme.bodyLarge),
                  ),
                ],
              ),
            ),
        ],
      );
}

/// 강조 안내 상자
class NoteBox extends StatelessWidget {
  const NoteBox(this.text, {super.key, this.color = AppColors.primaryLight});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration:
            BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
        child: Text(text,
            style: Theme.of(context)
                .textTheme
                .bodyMedium!
                .copyWith(color: AppColors.textPrimary)),
      );
}
