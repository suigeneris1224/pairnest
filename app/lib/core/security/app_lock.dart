import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

import '../../data/providers.dart';
import '../mascot/mascot.dart';
import '../motion/motion.dart';
import '../pref_keys.dart';
import '../theme/app_icons.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';

/// Face ID, Touch ID, a fingerprint, or the phone's passcode as fallback.
abstract class Authenticator {
  Future<bool> isSupported();
  Future<bool> authenticate(String reason);
}

class LocalAuthenticator implements Authenticator {
  final _auth = LocalAuthentication();

  @override
  Future<bool> isSupported() async {
    if (kIsWeb) return false;
    try {
      return await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> authenticate(String reason) async {
    try {
      // Not biometric-only: the passcode is the fallback when Face ID fails.
      return await _auth.authenticate(localizedReason: reason, persistAcrossBackgrounding: true);
    } catch (_) {
      return false;
    }
  }
}

final authenticatorProvider = Provider<Authenticator>((ref) => LocalAuthenticator());

/// Whether this phone can lock the app at all (hides the setting if not).
final appLockSupportedProvider = FutureProvider<bool>((ref) => ref.watch(authenticatorProvider).isSupported());

/// "Lock with Face ID": a choice for this phone, kept across sign-outs.
class AppLockNotifier extends Notifier<bool> {
  @override
  bool build() => ref.read(prefsProvider).getBool(PrefKeys.appLock) ?? false;

  /// Turning the lock on asks to authenticate first, so nobody locks a
  /// phone they can't unlock. Returns whether the change was made.
  Future<bool> set(bool on) async {
    if (on && !await ref.read(authenticatorProvider).authenticate('Turn on the lock for Pairnest')) return false;
    await ref.read(prefsProvider).setBool(PrefKeys.appLock, on);
    state = on;
    return true;
  }
}

final appLockEnabledProvider = NotifierProvider<AppLockNotifier, bool>(AppLockNotifier.new);

/// Android's FLAG_SECURE: a blank Recents thumbnail and no screenshots.
/// Set from MainActivity; a no-op everywhere else.
@visibleForTesting
const secureChannel = MethodChannel('pairnest/secure');

Future<void> _setSecure(bool on) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    await secureChannel.invokeMethod<void>('setSecure', on);
  } catch (_) {
    // Older builds without the channel: nothing to hide behind.
  }
}

/// Wraps the whole app. Covers it while it isn't in front (so balances
/// never show in the app switcher) and, when the lock is on, asks for
/// Face ID / fingerprint on launch and after [lockAfter] in the background.
class LockGate extends ConsumerStatefulWidget {
  const LockGate({super.key, required this.child, this.lockAfter = const Duration(seconds: 60), this.clock = DateTime.now});

  final Widget child;
  final Duration lockAfter;

  /// Injectable for tests.
  final DateTime Function() clock;

  @override
  ConsumerState<LockGate> createState() => _LockGateState();
}

class _LockGateState extends ConsumerState<LockGate> {
  late final AppLifecycleListener _lifecycle;
  late bool _locked;
  bool _covered = false;
  bool _authenticating = false;
  DateTime? _leftAt;

  @override
  void initState() {
    super.initState();
    _locked = ref.read(appLockEnabledProvider);
    _setSecure(_locked);
    _lifecycle = AppLifecycleListener(
      onInactive: () => setState(() => _covered = true),
      onHide: () => _leftAt ??= widget.clock(),
      onResume: _resumed,
    );
    if (_locked) WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _resumed() {
    final away = _leftAt == null ? Duration.zero : widget.clock().difference(_leftAt!);
    _leftAt = null;
    final lock = ref.read(appLockEnabledProvider) && !_authenticating && away >= widget.lockAfter;
    setState(() {
      _covered = false;
      if (lock) _locked = true;
    });
    if (lock) _unlock();
  }

  Future<void> _unlock() async {
    if (_authenticating || !mounted) return;
    _authenticating = true;
    try {
      final ok = await ref.read(authenticatorProvider).authenticate('Unlock Pairnest');
      if (ok && mounted) {
        Haptics.light();
        setState(() => _locked = false);
      }
    } finally {
      _authenticating = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(appLockEnabledProvider, (_, on) => _setSecure(on));
    final hidden = _locked || _covered;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Kept alive underneath, so unlocking lands where you left off,
        // but silent and still while hidden.
        ExcludeSemantics(
          excluding: hidden,
          child: TickerMode(enabled: !hidden, child: widget.child),
        ),
        if (hidden) _LockScreen(locked: _locked, onUnlock: _unlock),
      ],
    );
  }
}

class _LockScreen extends StatelessWidget {
  const _LockScreen({required this.locked, required this.onUnlock});

  final bool locked;
  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    return Material(
      color: p.background,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(Space.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const ExcludeSemantics(child: MascotPair(width: 150, animate: false)),
                const SizedBox(height: Space.xl),
                if (locked) ...[
                  Text(
                    'Pairnest is locked',
                    style: TextStyle(fontSize: TextSize.headline, fontWeight: FontWeight.w800, color: p.heading),
                  ),
                  const SizedBox(height: Space.sm),
                  Text('Unlock to see your nest.', style: TextStyle(color: p.muted)),
                  const SizedBox(height: Space.xl),
                  FilledButton.icon(onPressed: onUnlock, icon: const Icon(AppIcons.lockFill, size: 18), label: const Text('Unlock')),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
