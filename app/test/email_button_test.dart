import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:html/parser.dart';
import 'package:mbuniemail/features/reader/email_button.dart';
import 'package:mbuniemail/features/reader/email_view.dart';

const _link = 'https://x.test/verify?t=abc';

Future<List<String>> _tapButton(WidgetTester tester, String html) async {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final opened = <String>[];
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ListView(
          children: [
            EmailView(
              html: html,
              builder: (_) => HtmlWidget(
                html,
                buildAsync: false,
                customWidgetBuilder: (e) => emailButton(e, opened.add),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  // Tap the coloured area beside the words, not the words.
  final words = tester.getRect(find.text('Verify'));
  await tester.tapAt(Offset(words.left - 6, words.center.dy));
  return opened;
}

void main() {
  testWidgets('a padded link is a button all over', (tester) async {
    expect(
      await _tapButton(
        tester,
        '<p><a href="$_link" style="padding: 12px; '
        'background-color: #0066ff; color: #ffffff">Verify</a></p>',
      ),
      [_link],
    );
  });

  testWidgets('a one-link table is a button all over', (tester) async {
    expect(
      await _tapButton(
        tester,
        '<table width="600"><tr><td align="center"><table><tr>'
        '<td bgcolor="#0066ff"><a href="$_link">Verify</a></td>'
        '</tr></table></td></tr></table>',
      ),
      [_link],
    );
  });

  test('ordinary links and layout tables are left alone', () {
    for (final html in [
      '<a href="$_link">Verify</a>',
      '<table bgcolor="#eeeeee"><tr><td>Hi <a href="$_link">there</a></td></tr></table>',
      '<table><tr><td><a href="$_link">Verify</a></td></tr></table>',
    ]) {
      final element = parseFragment(html).children.first;
      expect(emailButton(element, (_) {}), isNull, reason: html);
    }
  });
}
