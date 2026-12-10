import 'package:flutter/material.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:html/dom.dart' as dom;

/// Mail draws its buttons ("Verify email") as a coloured box around a link. The
/// HTML renderer only makes the words tappable, which on a phone is a tiny target
/// inside what looks like a button. This replaces such a box with a real button.
///
/// Returns null for anything that is not a button, so it renders as usual.
Widget? emailButton(dom.Element element, void Function(String url) onTap) {
  final dom.Element link;
  final bool inline;
  switch (element.localName) {
    // <a style="background-color: …; padding: …">Verify</a>
    case 'a':
      link = element;
      inline = true;
      if (_background(element) == null ||
          !_style(element).containsKey('padding')) {
        return null;
      }
    // <table><tr><td bgcolor="…"><a>Verify</a></td></tr></table>
    case 'table':
      if (element.querySelector('table, img') != null) return null;
      final links = element.querySelectorAll('a[href]');
      if (links.length != 1 || _words(links.first) != _words(element)) {
        return null;
      }
      link = links.first;
      inline = false;
    default:
      return null;
  }

  final href = link.attributes['href'] ?? '';
  final label = _words(link);
  if (href.isEmpty || label.isEmpty || link.querySelector('img') != null) {
    return null;
  }
  final boxes = [link, ...element.querySelectorAll('td, th'), element];
  final background = boxes.map(_background).nonNulls.firstOrNull;
  if (background == null) return null;
  final foreground =
      _color(_style(link)['color']) ??
      (background.computeLuminance() > 0.4 ? Colors.black : Colors.white);

  final button = Material(
    color: background,
    borderRadius: BorderRadius.circular(8),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => onTap(href),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(color: foreground, fontWeight: FontWeight.w700),
        ),
      ),
    ),
  );
  if (inline) return InlineCustomWidget(child: button);
  return Align(
    alignment: _centred(element) ? Alignment.center : Alignment.centerLeft,
    child: button,
  );
}

String _words(dom.Element e) => e.text.replaceAll(RegExp(r'\s+'), ' ').trim();

Map<String, String> _style(dom.Element e) => {
  for (final d in (e.attributes['style'] ?? '').split(';'))
    if (d.contains(':'))
      d.substring(0, d.indexOf(':')).trim().toLowerCase(): d
          .substring(d.indexOf(':') + 1)
          .trim(),
};

Color? _background(dom.Element e) =>
    _color(_style(e)['background-color']) ?? _color(e.attributes['bgcolor']);

/// `#rgb`, `#rrggbb`, `rgb(…)` and the few names mail actually uses. White does
/// not count as a button colour for backgrounds, but is a valid text colour.
Color? _color(String? value) {
  final v = value?.replaceAll('!important', '').trim().toLowerCase();
  if (v == null) return null;
  if (v.startsWith('#')) {
    var hex = v.substring(1);
    if (hex.length == 3) hex = hex.split('').map((c) => '$c$c').join();
    final n = hex.length == 6 ? int.tryParse(hex, radix: 16) : null;
    return n == null ? null : Color(0xFF000000 | n);
  }
  final rgb = RegExp(r'^rgb\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)').firstMatch(v);
  if (rgb != null) {
    return Color.fromARGB(
      255,
      int.parse(rgb[1]!),
      int.parse(rgb[2]!),
      int.parse(rgb[3]!),
    );
  }
  return const {
    'white': Colors.white,
    'black': Colors.black,
    'blue': Color(0xFF0000FF),
    'green': Color(0xFF008000),
    'red': Color(0xFFFF0000),
  }[v];
}

bool _centred(dom.Element table) {
  for (dom.Element? e = table; e != null; e = e.parent) {
    if (e.attributes['align'] == 'center' ||
        _style(e)['text-align'] == 'center') {
      return true;
    }
  }
  return false;
}
