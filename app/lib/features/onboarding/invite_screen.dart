import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/mascot/mascot.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/palettes.dart';
import '../../core/theme/tokens.dart';
import '../../data/providers.dart';
import '../us/us_screen.dart';
import 'onboarding_frame.dart';

/// Right after the nest is made: Pairnest only works with two, so the
/// invite gets its own moment, with a Share button.
class InviteScreen extends ConsumerWidget {
  const InviteScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pn;
    final me = ref.watch(sessionProvider).value;
    final code = me?.couple?.inviteCode ?? '';
    final partner = me?.partnerName;
    final who = partner ?? 'your partner';

    Future<void> share() async {
      await SharePlus.instance.share(
        ShareParams(
          text: 'Join our nest on Pairnest! Open the app, tap "I have an invite code" and enter $code.',
          subject: 'Our Pairnest invite',
        ),
      );
      if (context.mounted) context.go('/ready');
    }

    return OnboardingFrame(
      body: OnboardingBody(
        center: true,
        hero: const MascotPair(width: 180, bubbles: true, heart: false, animate: true),
        title: partner == null ? 'Invite your partner' : 'Invite $partner',
        subtitle: 'Pairnest works best with two. Send $who this code; they tap "I have an invite code" and you\'re linked.',
        children: [
          if (code.isNotEmpty) InviteCode(code: code),
          const SizedBox(height: Space.lg),
          Text(
            'You can find it again anytime in Us.',
            textAlign: TextAlign.center,
            style: TextStyle(color: p.muted, fontSize: TextSize.caption),
          ),
        ],
      ),
      actions: OnboardingActions(
        primary: FilledButton.icon(
          onPressed: code.isEmpty ? null : share,
          icon: const Icon(AppIcons.share, size: 18),
          label: const Text('Share invite'),
        ),
        secondary: TextButton(onPressed: () => context.go('/ready'), child: const Text("I'll do it later")),
      ),
    );
  }
}
