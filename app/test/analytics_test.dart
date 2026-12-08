import 'package:flutter_test/flutter_test.dart';
import 'package:pairnest/core/analytics.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RecordingAnalytics implements Analytics {
  final events = <AnalyticsEvent>[];

  @override
  void log(AnalyticsEvent event) => events.add(event);
}

void main() {
  test('each funnel step is sent once per phone', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final analytics = RecordingAnalytics();
    final funnel = Funnel(analytics, prefs);

    funnel.reached(AnalyticsEvent.firstExpense);
    funnel.reached(AnalyticsEvent.firstExpense);
    funnel.reached(AnalyticsEvent.firstGoal);
    expect(analytics.events, [AnalyticsEvent.firstExpense, AnalyticsEvent.firstGoal]);

    // Still once after the app restarts.
    Funnel(analytics, prefs).reached(AnalyticsEvent.firstExpense);
    expect(analytics.events, hasLength(2));
  });

  test('the default sends nothing anywhere', () {
    expect(() => const NoopAnalytics().log(AnalyticsEvent.onboardingComplete), returnsNormally);
  });
}
