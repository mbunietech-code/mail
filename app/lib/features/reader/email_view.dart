import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// Shows HTML mail the way its author designed it, on any screen:
///
/// * Mail that brings its own colours was written for a white page. In dark mode
///   it gets one, otherwise light text lands on the mail's own light boxes and
///   things like sign-in codes disappear.
/// * Mail laid out wider than the screen (the usual 600px table) is laid out at
///   that width and scaled down to fit, instead of being squashed or cut off.
class EmailView extends StatelessWidget {
  const EmailView({super.key, required this.html, required this.builder});

  final String html;

  /// Builds the rendered mail. Called under the theme it should be drawn with.
  final Widget Function(BuildContext context) builder;

  @override
  Widget build(BuildContext context) {
    final width = emailDesignWidth(html);
    Widget body = Builder(builder: builder);
    if (width != null) {
      final child = body;
      body = LayoutBuilder(
        builder: (context, constraints) => constraints.maxWidth >= width
            ? child
            : FittedBox(
                fit: BoxFit.fitWidth,
                alignment: Alignment.topLeft,
                child: SizedBox(width: width, child: child),
              ),
      );
    }

    if (Theme.of(context).brightness != Brightness.dark ||
        !emailSetsColors(html)) {
      return body;
    }
    final paper = AppTheme.light();
    return Theme(
      data: paper,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: DefaultTextStyle(
          style: paper.textTheme.bodyMedium!,
          child: body,
        ),
      ),
    );
  }
}

final _colors = RegExp(
  r'''\sbgcolor\s*=|\sstyle\s*=\s*("[^"]*|'[^']*)(?<![\w-])(background-)?color\s*:''',
  caseSensitive: false,
);

/// Whether the (server-sanitised) mail picks any text or background colour.
bool emailSetsColors(String html) => _colors.hasMatch(html);

final _layoutTag = RegExp(r'<(table|td|th|div)\b[^>]*>', caseSensitive: false);
final _widthAttribute = RegExp(
  r'''\swidth\s*=\s*["']?(\d+)(?:px)?(?![\d%])''',
  caseSensitive: false,
);
final _widthStyle = RegExp(
  r'''(?:["';]\s*)(?:min-)?width\s*:\s*(\d+)(?:\.\d+)?px''',
  caseSensitive: false,
);
// "width: 100%" or "max-width" mean the author lets the box shrink.
final _fluid = RegExp(
  r'''(?:["';]\s*)(?:max-width\s*:|width\s*:\s*\d+%)''',
  caseSensitive: false,
);

/// The widest fixed-width box in the mail, or null if nothing forces a width.
/// Capped so one absurd value cannot shrink the text to nothing.
double? emailDesignWidth(String html) {
  var widest = 0;
  for (final match in _layoutTag.allMatches(html)) {
    final tag = match[0]!;
    if (_fluid.hasMatch(tag)) continue;
    for (final pattern in [_widthAttribute, _widthStyle]) {
      for (final w in pattern.allMatches(tag)) {
        widest = max(widest, int.tryParse(w[1]!) ?? 0);
      }
    }
  }
  return widest == 0 ? null : min(widest, 800).toDouble();
}
