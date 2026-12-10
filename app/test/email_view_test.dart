import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:mbuniemail/features/reader/email_view.dart';

const _mail =
    '<table width="600"><tr><td style="background-color: #f4f4f4">'
    'Your code is <b>482913</b></td></tr></table>';

Future<void> _pump(
  WidgetTester tester, {
  required String html,
  Brightness brightness = Brightness.light,
}) async {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(brightness: brightness),
      home: Scaffold(
        body: ListView(
          children: [
            EmailView(
              html: html,
              builder: (_) => HtmlWidget(html, buildAsync: false),
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('reads the fixed width of a mail', () {
    expect(emailDesignWidth(_mail), 600);
    expect(emailDesignWidth('<div style="width: 640px">x</div>'), 640);
    expect(emailDesignWidth('<table width="5000"></table>'), 800);
    expect(emailDesignWidth('<table width="100%"></table>'), isNull);
    expect(
      emailDesignWidth('<table width="600" style="max-width: 600px"></table>'),
      isNull,
    );
    expect(emailDesignWidth('<p>Hello</p>'), isNull);
  });

  test('knows when a mail picks its own colours', () {
    expect(emailSetsColors(_mail), isTrue);
    expect(emailSetsColors('<td bgcolor="#fff">x</td>'), isTrue);
    expect(emailSetsColors('<p style="color: red">x</p>'), isTrue);
    expect(emailSetsColors('<p style="border-color: red">x</p>'), isFalse);
    expect(emailSetsColors('<p>color: red</p>'), isFalse);
  });

  testWidgets('a wide mail is scaled to the phone width', (tester) async {
    await _pump(tester, html: _mail);
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(FittedBox)).width, 360);
    expect(tester.getSize(find.byType(HtmlWidget)).width, 600);
  });

  testWidgets('a coloured mail gets a white page in dark mode', (tester) async {
    await _pump(tester, html: _mail, brightness: Brightness.dark);
    final context = tester.element(find.byType(HtmlWidget));
    expect(Theme.of(context).brightness, Brightness.light);
  });

  testWidgets('a plain mail keeps the dark theme', (tester) async {
    await _pump(tester, html: '<p>Hello</p>', brightness: Brightness.dark);
    final context = tester.element(find.byType(HtmlWidget));
    expect(Theme.of(context).brightness, Brightness.dark);
  });
}
