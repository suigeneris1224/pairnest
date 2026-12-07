import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models.dart';
import '../../data/providers.dart';
import 'nest_ui.dart';

/// A goal's cover photo, or its painted scene until the couple adds one.
/// [kind] picks the scene when there's no goal (e.g. `date` for date nights).
class GoalBanner extends ConsumerWidget {
  const GoalBanner({super.key, this.goal, this.kind, this.height = 90, this.radius = 16});

  final Goal? goal;
  final String? kind;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Plans carry a copy of their goal; prefer the latest so a new photo shows everywhere.
    final g = goal == null ? null : ref.watch(goalsProvider).value?.where((x) => x.id == goal!.id).firstOrNull ?? goal;
    final version = g?.photoVersion;
    final photo = version == null ? null : ref.watch(goalPhotoProvider((g!.id, version))).value;
    return SceneBanner(kind: kind ?? g?.icon ?? 'star', photo: photo, height: height, radius: radius);
  }
}
