import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/nexora_theme.dart';

class CredentialsCard extends StatelessWidget {
  const CredentialsCard({super.key, required this.receipt});

  final Map<String, dynamic> receipt;

  @override
  Widget build(BuildContext context) {
    final den = receipt['den']?.toString() ?? '';
    final sent = receipt['sent'] == true;
    final temp = receipt['temporary']?.toString() ?? '';
    final label = den.startsWith('SIP')
        ? 'Teacher SIP ID'
        : den.startsWith('ADM')
        ? 'Admin ID'
        : 'DEN ID';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F7FC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: NexoraTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: SelectableText(
                  den,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Copy ID',
                icon: const Icon(Icons.copy_rounded, size: 18),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: den));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('ID copied to clipboard')),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (sent)
            const Text(
              'Your temporary password was sent to your registered email. Check your spam folder if needed.',
              style: TextStyle(color: NexoraTokens.textMuted, height: 1.45),
            )
          else ...[
            Text(
              'Temporary password',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: SelectableText(
                    temp,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Copy password',
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: temp));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Temporary password copied'),
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Save this password and share it privately with the account holder. It will only be shown once.',
              style: TextStyle(color: NexoraTokens.textMuted, height: 1.45),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            'Expires in 24 hours',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
