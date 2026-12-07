import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Whether this build should feel like iOS (Cupertino pickers, swipe-back
/// pages, large collapsing titles). Follows [debugDefaultTargetPlatformOverride]
/// so tests can switch platforms.
bool get isCupertinoPlatform => defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.macOS;

/// Like [isCupertinoPlatform], from the theme, for widgets.
bool isCupertino(BuildContext context) {
  final platform = Theme.of(context).platform;
  return platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
}
