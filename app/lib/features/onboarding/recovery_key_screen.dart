import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/mascot/mascot.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/palettes.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';
import '../../core/theme/tokens.dart';
import 'onboarding_frame.dart';

/// Shown once, right after onboarding: the key that gets you back in on a
/// new phone if your partner can't re-link you.
class RecoveryKeyScreen extends ConsumerStatefulWidget {
  const RecoveryKeyScreen({super.key});

  @override
  ConsumerState<RecoveryKeyScreen> createState() => _RecoveryKeyScreenState();
}

class _RecoveryKeyScreenState extends ConsumerState<RecoveryKeyScreen> {
  bool _saved = false;

  @override
  Widget build(BuildContext context) {
    final key = ref.watch(pendingRecoveryKeyProvider) ?? '';
    return OnboardingFrame(
      body: OnboardingBody(
        center: true,
        hero: const MascotPair(width: 140, heart: true, leaves: false),
        title: 'Save your recovery key',
        subtitle:
            "Pairnest doesn't know your email, so this key is how you get back in if you lose this phone "
            "and your partner can't re-link you. Keep it somewhere safe, like your notes or password manager.",
        children: [
          RecoveryKeyCard(recoveryKey: key, share: true),
          const SizedBox(height: Space.lg),
          NestSwitchRow(
            title: "I've saved it somewhere safe",
            icon: AppIcons.lockFill,
            value: _saved,
            onChanged: (v) => setState(() => _saved = v),
          ),
        ],
      ),
      actions: OnboardingActions(
        primary: FilledButton(
          onPressed: _saved ? () => ref.read(pendingRecoveryKeyProvider.notifier).saved() : null,
          child: const Text('Continue'),
        ),
      ),
    );
  }
}

/// A recovery key in readable groups, with Copy (and optionally Share).
class RecoveryKeyCard extends StatelessWidget {
  const RecoveryKeyCard({super.key, required this.recoveryKey, this.share = false});

  final String recoveryKey;
  final bool share;

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    final groups = recoveryKey.split('-');
    return PairnestCard(
      child: Column(
        children: [
          Semantics(
            label: 'Recovery key ${recoveryKey.split('').join(' ')}',
            excludeSemantics: true,
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: Space.sm,
              runSpacing: Space.sm,
              children: [
                for (final g in groups)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm),
                    decoration: BoxDecoration(color: p.soft.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(Radii.field - 6)),
                    child: Text(
                      g,
                      style: TextStyle(
                        fontSize: TextSize.headline,
                        fontFeatures: tabular,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.5,
                        color: p.heading,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: Space.lg),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: recoveryKey));
                    showSnack(context, 'Recovery key copied');
                  },
                  icon: const Icon(AppIcons.copy, size: 18),
                  label: const Text('Copy'),
                ),
              ),
              if (share) ...[
                const SizedBox(width: Space.md),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => SharePlus.instance.share(
                      ShareParams(text: 'My Pairnest recovery key: $recoveryKey', subject: 'Pairnest recovery key'),
                    ),
                    icon: const Icon(AppIcons.share, size: 18),
                    label: const Text('Save to…'),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
