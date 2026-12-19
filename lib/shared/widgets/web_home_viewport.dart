import 'package:flutter/widgets.dart';

/// Preserves the browser width while legacy home sections use a scaled MediaQuery.
class WebHomeViewport extends InheritedWidget {
  const WebHomeViewport({required this.width, required super.child, super.key});

  final double width;

  static double? widthOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WebHomeViewport>()?.width;

  @override
  bool updateShouldNotify(WebHomeViewport oldWidget) =>
      width != oldWidget.width;
}
