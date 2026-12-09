import 'package:flutter/widgets.dart';

/// Lets a page know when it is on top again. Only whole pages count, so closing
/// a bottom sheet does not.
final RouteObserver<PageRoute<dynamic>> routeObserver =
    RouteObserver<PageRoute<dynamic>>();
