import 'package:flutter/material.dart';

import 'route_names.dart';

/// Opens a top-level page from the drawer or the bottom bar. Home always stays
/// at the bottom of the stack: from Home a page is pushed on top, and from one
/// page to another it is swapped, so back always returns to Home instead of
/// piling up pages (or leaving the app).
void openTopLevel(BuildContext context, String route) {
  final current = ModalRoute.of(context)?.settings.name;
  if (current == route) return;
  final navigator = Navigator.of(context);
  if (route == AppRoutes.home) {
    navigator.popUntil((r) => r.settings.name == AppRoutes.home);
  } else if (current == AppRoutes.home) {
    navigator.pushNamed(route);
  } else {
    navigator.pushReplacementNamed(route);
  }
}
