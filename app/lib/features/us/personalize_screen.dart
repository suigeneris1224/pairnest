import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/format.dart';
import '../../core/security/app_lock.dart';
import '../../core/theme/app_icons.dart';
import '../../core/widgets/nest_ui.dart';
import '../../core/theme/palettes.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/member_avatar.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../onboarding/recovery_key_screen.dart';
import '../theme_select/theme_select_screen.dart';
import 'us_screen.dart';
import '../../core/theme/tokens.dart';

class PersonalizeScreen extends ConsumerStatefulWidget {
  const PersonalizeScreen({super.key});

  @override
  ConsumerState<PersonalizeScreen> createState() => _PersonalizeScreenState();
}

class _PersonalizeScreenState extends ConsumerState<PersonalizeScreen> {
  int _tab = 0;
  late String _pending = ref.read(themeProvider).id;
  bool _busy = false;

  Future<void> _saveTheme() async {
    setState(() => _busy = true);
    try {
      await ref.read(themeProvider.notifier).select(_pending, share: true);
      if (mounted) showSnack(context, 'Theme saved for both of you');
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    return Scaffold(
      body: NestBackground(
        child: SafeArea(
          child: Column(
            children: [
              const PageHeader('Personalize'),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: PillTabs(labels: const ['Theme', 'Settings'], index: _tab, onChanged: (i) => setState(() => _tab = i)),
              ),
              Expanded(
                child: _tab == 0
                    ? ListView(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                        children: [
                          Text('Choose your theme', style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 4),
                          Text(
                            'This theme will be shared across your couple space.',
                            style: TextStyle(color: p.muted, fontSize: TextSize.caption),
                          ),
                          const SizedBox(height: 16),
                          for (final palette in allPalettes) ...[
                            _PaletteRow(
                              palette: palette,
                              selected: palette.id == _pending,
                              onTap: () {
                                setState(() => _pending = palette.id);
                                ref.read(themeProvider.notifier).select(palette.id);
                              },
                            ),
                            const SizedBox(height: 12),
                          ],
                        ],
                      )
                    : const _Settings(),
              ),
              // Kept within thumb reach below the list.
              if (_tab == 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: FilledButton(onPressed: _busy ? null : _saveTheme, child: const Text('Save Theme')),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaletteRow extends StatelessWidget {
  const _PaletteRow({required this.palette, required this.selected, required this.onTap});

  final PairnestPalette palette;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    return Semantics(
      selected: selected,
      child: PairnestCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        color: selected ? p.soft.withValues(alpha: 0.6) : null,
        child: Row(
          children: [
            PaletteSwatch(palette: palette, size: 30),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(palette.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(
                    palette.tagline,
                    style: TextStyle(color: p.muted, fontSize: TextSize.caption),
                  ),
                ],
              ),
            ),
            Icon(selected ? AppIcons.checkFill : AppIcons.circle, color: selected ? p.primaryDeep : p.border),
          ],
        ),
      ),
    );
  }
}

class _Settings extends ConsumerWidget {
  const _Settings();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(meProvider);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        PairnestCard(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            children: [
              const _MyPhotoTile(),
              NestRow(
                icon: AppIcons.heart,
                tone: Pastel.peach,
                leading: me.partner == null ? null : MemberAvatar(userId: me.partner!.id, name: me.partner!.name, size: 40),
                title: me.partner?.name ?? 'No partner yet',
                subtitle: me.partner == null ? 'Share your invite code below' : 'Your partner',
              ),
              // A server address means nothing to a couple; it's for whoever is building the app.
              if (kDebugMode || apiUrl.isEmpty)
                NestRow(
                  icon: AppIcons.cloud,
                  tone: Pastel.sky,
                  title: 'Data source',
                  subtitle: apiUrl.isEmpty ? 'Demo data on this device' : apiUrl,
                ),
            ],
          ),
        ),
        if (ref.watch(appLockSupportedProvider).value ?? false) ...[
          const SizedBox(height: 16),
          PairnestCard(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: NestSwitchRow(
              title: 'Lock Pairnest',
              subtitle: 'Ask for Face ID, fingerprint or your passcode when the app opens',
              icon: AppIcons.lockFill,
              tone: Pastel.lavender,
              value: ref.watch(appLockEnabledProvider),
              onChanged: (on) => ref.read(appLockEnabledProvider.notifier).set(on),
            ),
          ),
        ],
        const SizedBox(height: 16),
        const FieldLabel('Invite code', padding: EdgeInsets.fromLTRB(4, 0, 0, 8)),
        InviteCode(code: me.couple!.inviteCode),
        const SizedBox(height: 24),
        const FieldLabel('Phones & recovery', padding: EdgeInsets.fromLTRB(4, 0, 0, 8)),
        PairnestCard(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            children: [
              NestRow(
                icon: AppIcons.phoneSetup,
                tone: Pastel.sky,
                title: 'Re-link a phone',
                subtitle: switch (me.partner) {
                  null => 'Once your partner joins, you can sign them back in here',
                  Member(deleted: true) => 'Your partner deleted their account',
                  final partner => 'Sign ${partner.name} back in on a new phone',
                },
                enabled: me.activePartner != null,
                onTap: () => _relink(context, ref),
              ),
              NestRow(
                icon: AppIcons.devices,
                tone: Pastel.lavender,
                title: 'Phones',
                subtitle: 'See where your account is signed in, and sign a phone out',
                onTap: () => showModalBottomSheet<void>(
                  context: context,
                  useRootNavigator: true,
                  isScrollControlled: true,
                  builder: (_) => const _PhonesSheet(),
                ),
              ),
              NestRow(
                icon: AppIcons.key,
                tone: Pastel.peach,
                title: 'New recovery key',
                subtitle: 'Lost yours? Make a new one; the old one stops working',
                onTap: () => _newKey(context, ref),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          icon: const Icon(AppIcons.phoneRemove),
          label: const Text('Remove this phone'),
          onPressed: () => _removePhone(context, ref),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
          icon: const Icon(AppIcons.delete),
          label: const Text('Delete account'),
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            useRootNavigator: true,
            isScrollControlled: true,
            builder: (_) => const _DeleteAccountSheet(),
          ),
        ),
      ],
    );
  }

  Future<void> _relink(BuildContext context, WidgetRef ref) async {
    try {
      final r = await ref.read(repositoryProvider).relinkCode();
      if (!context.mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        builder: (sheet) => _CodeSheet(
          title: 'Re-link ${r.forName}',
          message:
              'On ${r.forName}\'s new phone, open Pairnest and tap "I already have a nest", then enter this code. '
              'It works once, until ${timeLabel(r.expiresAt)}. ${r.forName}\'s other phones stay signed in, '
              'and you\'ll both see the new phone in your updates.',
          code: r.code,
        ),
      );
    } catch (e) {
      if (context.mounted) showSnack(context, friendlyError(e));
    }
  }

  Future<void> _newKey(BuildContext context, WidgetRef ref) async {
    final ok = await confirmDialog(
      context,
      title: 'Make a new recovery key?',
      message: 'Your old recovery key will stop working.',
      keepLabel: 'Cancel',
      confirmLabel: 'Make new key',
    );
    if (!ok || !context.mounted) return;
    try {
      final key = await ref.read(repositoryProvider).newRecoveryKey();
      if (!context.mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        builder: (sheet) => _CodeSheet(
          title: 'Your new recovery key',
          message: "Save it somewhere safe. It's the only way back in if you lose this phone and your partner can't re-link you.",
          code: key,
        ),
      );
    } catch (e) {
      if (context.mounted) showSnack(context, friendlyError(e));
    }
  }

  Future<void> _removePhone(BuildContext context, WidgetRef ref) async {
    final ok = await confirmDialog(
      context,
      title: 'Remove this phone?',
      message: "Your nest stays safe, but to get back in you'll need your recovery key or a code from your partner's phone.",
      keepLabel: 'Cancel',
      confirmLabel: 'Remove',
    );
    if (ok) await ref.read(sessionProvider.notifier).logout();
  }
}

/// Deletes the account for good, after the recovery key and a tick confirm it.
class _DeleteAccountSheet extends ConsumerStatefulWidget {
  const _DeleteAccountSheet();

  @override
  ConsumerState<_DeleteAccountSheet> createState() => _DeleteAccountSheetState();
}

class _DeleteAccountSheetState extends ConsumerState<_DeleteAccountSheet> {
  final _key = TextEditingController();
  bool _sure = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final navigator = Navigator.of(context);
    try {
      await ref.read(sessionProvider.notifier).deleteAccount(_key.text);
      navigator.pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = friendlyError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    final partner = ref.watch(meProvider).activePartner;
    final error = Theme.of(context).colorScheme.error;
    final body = TextStyle(color: p.muted, height: 1.4);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SheetTitle('Delete your account?'),
              const SizedBox(height: 8),
              Text(
                'Your name, photo, recovery key, feelings, Money Talk answers, paydays and personal wallets are erased, '
                "and every phone is signed out. This can't be undone.",
                style: body,
              ),
              const SizedBox(height: 12),
              Text(
                partner == null
                    ? "You're the only one in your nest, so the whole nest is deleted too."
                    : '${partner.name} keeps your nest. Shared expenses, goals and settle-ups stay so their totals add up, '
                          'shown as "Former partner" instead of your name.',
                style: body,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _key,
                enabled: !_busy,
                autocorrect: false,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(labelText: 'Your recovery key', hintText: 'XXXX-XXXX-XXXX-XXXX', errorText: _error),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              Text('Lost it? Make a new one in Phones & recovery, then come back.', style: body.copyWith(fontSize: TextSize.caption)),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _sure,
                onChanged: _busy ? null : (v) => setState(() => _sure = v ?? false),
                title: const Text('I understand my account will be deleted for good'),
              ),
              const SizedBox(height: 8),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: error, foregroundColor: Theme.of(context).colorScheme.onError),
                onPressed: _busy || !_sure || _key.text.trim().isEmpty ? null : _delete,
                child: _busy
                    ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                    : const Text('Delete account'),
              ),
              TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: const Text('Cancel')),
            ],
          ),
        ),
      ),
    );
  }
}

/// The phones signed in to your account, each with Sign out.
class _PhonesSheet extends ConsumerWidget {
  const _PhonesSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pn;
    final devices = ref.watch(devicesProvider);
    return SheetScaffold(
      title: 'Phones',
      children: [
        Text(
          "Don't recognise one? Sign it out. Phones added with your partner's code are marked.",
          style: TextStyle(color: p.muted, fontSize: TextSize.caption, height: 1.4),
        ),
        const SizedBox(height: 8),
        switch (devices) {
          AsyncData(:final value) => Column(
            children: [
              for (final d in value)
                NestRow(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  icon: d.current ? AppIcons.phone : (d.relinked ? AppIcons.phoneSetup : AppIcons.devices),
                  tone: d.current ? Pastel.sage : Pastel.sky,
                  title: d.current ? 'This phone' : (d.relinked ? 'Added with a re-link code' : 'Another phone'),
                  subtitle: [
                    if (d.createdAt != null) 'Signed in ${shortDate(d.createdAt!)}',
                    if (d.lastUsedAt != null && !d.current) 'last used ${shortDate(d.lastUsedAt!)}',
                  ].join(' · '),
                  trailing: d.current ? null : TextButton(onPressed: () => _signOut(context, ref, d), child: const Text('Sign out')),
                ),
            ],
          ),
          AsyncError(:final error) => Text(friendlyError(error), style: TextStyle(color: p.muted)),
          _ => const Column(children: [SizedBox(height: 8), Skeleton(height: 56), SizedBox(height: 8), Skeleton(height: 56)]),
        },
      ],
    );
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref, Device d) async {
    try {
      await ref.read(repositoryProvider).removeDevice(d.id);
      ref.invalidate(devicesProvider);
      if (context.mounted) showSnack(context, 'That phone was signed out.');
    } catch (e) {
      if (context.mounted) showSnack(context, friendlyError(e));
    }
  }
}

/// A one-time code or key with a Copy button.
class _CodeSheet extends StatelessWidget {
  const _CodeSheet({required this.title, required this.message, required this.code});

  final String title;
  final String message;
  final String code;

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    // Scrolls rather than overflowing on short screens or with large text.
    return SheetScaffold(
      title: title,
      action: FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Done')),
      children: [
        Text(message, style: TextStyle(color: p.muted, height: 1.4)),
        const SizedBox(height: 16),
        RecoveryKeyCard(recoveryKey: code),
      ],
    );
  }
}

/// Your name and photo; tap to choose, take or remove a photo.
class _MyPhotoTile extends ConsumerStatefulWidget {
  const _MyPhotoTile();

  @override
  ConsumerState<_MyPhotoTile> createState() => _MyPhotoTileState();
}

class _MyPhotoTileState extends ConsumerState<_MyPhotoTile> {
  bool _busy = false;

  Future<void> _change() async {
    final me = ref.read(meProvider);
    final hasPhoto = me.user.avatarVersion != null;
    final choice = await showActionSheet<String>(
      context,
      title: 'Your photo',
      footer: 'Only you and ${me.partner?.name ?? 'your partner'} can see your photo. Location data is removed.',
      actions: [
        const SheetAction('gallery', icon: AppIcons.photos, label: 'Choose photo', tone: Pastel.sky),
        if (!kIsWeb) const SheetAction('camera', icon: AppIcons.camera, label: 'Take photo', tone: Pastel.lavender),
        if (hasPhoto) const SheetAction('remove', icon: AppIcons.delete, label: 'Remove photo', destructive: true),
      ],
    );
    if (choice == null || !mounted) return;

    final repo = ref.read(repositoryProvider);
    final session = ref.read(sessionProvider.notifier);
    try {
      if (choice == 'remove') {
        setState(() => _busy = true);
        session.updateMe(await repo.removeAvatar());
        if (mounted) showSnack(context, 'Photo removed');
      } else {
        final bytes = await ref.read(photoPickerProvider)(choice == 'camera' ? ImageSource.camera : ImageSource.gallery);
        if (bytes == null || !mounted) return;
        setState(() => _busy = true);
        session.updateMe(await repo.uploadAvatar(bytes, 'photo.jpg'));
        if (mounted) showSnack(context, 'Photo updated');
      }
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    final me = ref.watch(meProvider);
    return NestRow(
      onTap: _busy ? null : _change,
      leading: Tooltip(
        message: 'Change your photo',
        child: SizedBox.square(
          dimension: 52,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              MemberAvatar(userId: me.user.id, name: me.user.name, size: 52),
              if (_busy)
                const Positioned.fill(
                  child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator(strokeWidth: 2.5)),
                ),
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: p.primaryDeep,
                    shape: BoxShape.circle,
                    border: Border.all(color: p.surface, width: 2),
                  ),
                  child: Icon(AppIcons.cameraFill, size: 12, color: p.onPrimary),
                ),
              ),
            ],
          ),
        ),
      ),
      title: me.user.name,
      subtitle: me.user.avatarVersion == null ? 'Add a photo · Anonymous: no email, no password' : 'Anonymous: no email, no password',
    );
  }
}
