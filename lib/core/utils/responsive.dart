import 'package:flutter/material.dart';

enum ScreenSize { mobile, tablet, desktop }

class Responsive {
  static const mobileBreakpoint = 600.0;
  static const tabletBreakpoint = 1024.0;

  static ScreenSize of(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width < mobileBreakpoint) return ScreenSize.mobile;
    if (width < tabletBreakpoint) return ScreenSize.tablet;
    return ScreenSize.desktop;
  }

  static bool isMobile(BuildContext context) =>
      of(context) == ScreenSize.mobile;

  static bool isTablet(BuildContext context) =>
      of(context) == ScreenSize.tablet;

  static bool isDesktop(BuildContext context) =>
      of(context) == ScreenSize.desktop;

  static double contentMaxWidth(BuildContext context) {
    return switch (of(context)) {
      ScreenSize.mobile => double.infinity,
      ScreenSize.tablet => 900,
      ScreenSize.desktop => 1200,
    };
  }

  static EdgeInsets pagePadding(BuildContext context) {
    return switch (of(context)) {
      ScreenSize.mobile => const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ScreenSize.tablet => const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      ScreenSize.desktop => const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
    };
  }

  static int gridColumns(BuildContext context) {
    return switch (of(context)) {
      ScreenSize.mobile => 1,
      ScreenSize.tablet => 2,
      ScreenSize.desktop => 3,
    };
  }
}
