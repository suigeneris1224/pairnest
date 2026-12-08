import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/providers.dart';

/// The few product moments worth counting. Events carry no properties at
/// all: no names, amounts, notes or ids, so nothing personal can leak.
enum AnalyticsEvent { onboardingComplete, partnerJoined, firstExpense, firstGoal }

/// Where events go. Nothing is chosen yet: the default drops them, and a
/// vendor (or our own endpoint) is a single override of
/// [analyticsProvider] later.
abstract interface class Analytics {
  void log(AnalyticsEvent event);
}

class NoopAnalytics implements Analytics {
  const NoopAnalytics();

  @override
  void log(AnalyticsEvent event) {}
}

final analyticsProvider = Provider<Analytics>((ref) => const NoopAnalytics());

/// Funnel steps happen once per phone: "first expense" is only the first.
class Funnel {
  Funnel(this._analytics, this._prefs);

  final Analytics _analytics;
  final SharedPreferences _prefs;

  void reached(AnalyticsEvent event) {
    final key = 'funnel_${event.name}';
    if (_prefs.getBool(key) ?? false) return;
    _prefs.setBool(key, true);
    _analytics.log(event);
  }
}

final funnelProvider = Provider<Funnel>((ref) => Funnel(ref.watch(analyticsProvider), ref.watch(prefsProvider)));
