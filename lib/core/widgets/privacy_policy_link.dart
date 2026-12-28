import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class PrivacyPolicyLink extends StatelessWidget {
  const PrivacyPolicyLink({super.key});

  static const url = 'https://thanoon12k.github.io/app-privacy-policies/joosa/';

  @override
  Widget build(BuildContext context) => TextButton.icon(
        icon: const Icon(Icons.privacy_tip_outlined),
        label: const Text('سياسة الخصوصية'),
        onPressed: () async {
          try {
            if (await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)) return;
          } catch (_) {
            // The URL stays available as text if no browser can be launched.
          }
          if (context.mounted) {
            await showDialog<void>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('سياسة الخصوصية'),
                content: const SelectableText(url, textDirection: TextDirection.ltr),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('إغلاق'),
                  ),
                ],
              ),
            );
          }
        },
      );
}
