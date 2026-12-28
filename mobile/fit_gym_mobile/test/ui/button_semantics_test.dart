import 'dart:io';

import 'package:fit_gym_mobile/core/ui/fit_theme.dart';
import 'package:fit_gym_mobile/core/ui/fit_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The arguments of the Semantics call that opens at [start], without nested ones.
String _topLevel(String source, int start) {
  final out = StringBuffer();
  var depth = 0;
  for (var i = start; i < source.length; i++) {
    final c = source[i];
    if (')]}'.contains(c) && --depth < 0) break;
    if (depth == 0) out.write(c);
    if ('([{'.contains(c)) depth++;
  }
  return out.toString();
}

/// Whether the call that opens at [start] is still open at [end].
bool _encloses(String source, int start, int end) {
  var depth = 1;
  for (var i = start; i < end && depth > 0; i++) {
    if ('([{'.contains(source[i])) depth++;
    if (')]}'.contains(source[i])) depth--;
  }
  return depth > 0;
}

void main() {
  testWidgets('a screen reader can press a FitButton', (tester) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    Widget app(VoidCallback? onPressed) => MaterialApp(
      theme: buildFitTheme(),
      home: Scaffold(
        body: FitButton(label: 'Lưu', onPressed: onPressed),
      ),
    );
    await tester.pumpWidget(app(() => taps++));
    tester.semantics.tap(find.semantics.byLabel('Lưu'));
    await tester.pumpAndSettle();
    expect(taps, 1);

    await tester.pumpWidget(app(null));
    expect(
      tester.getSemantics(find.byType(FitButton)),
      isNot(isSemantics(hasTapAction: true)),
    );
    handle.dispose();
  });

  // excludeSemantics drops the child's tap action too, so the button must declare its own.
  test('every button that hides its child keeps a tap action', () {
    final broken = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final source = f.readAsStringSync();
      for (final m in RegExp(r'\bSemantics\(').allMatches(source)) {
        final args = _topLevel(source, m.end);
        if (args.contains('button:') &&
            args.contains('excludeSemantics: true') &&
            !args.contains('onTap:')) {
          final line = '\n'.allMatches(source.substring(0, m.start)).length + 1;
          broken.add('${f.path}:$line');
        }
      }
    }
    expect(broken, isEmpty);
  });

  // Without a role a screen reader reads the row as plain text, and Windows offers no press action.
  test('every InkWell sits inside a Semantics that names its role', () {
    final broken = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final source = f.readAsStringSync();
      for (final m in RegExp(r'\bInkWell\(').allMatches(source)) {
        final named = RegExp(r'\bSemantics\(')
            .allMatches(source.substring(0, m.start))
            .where((s) => _encloses(source, s.end, m.start))
            .any(
              (s) =>
                  RegExp(r'\b(button|checked):')
                      .hasMatch(_topLevel(source, s.end)),
            );
        if (!named) {
          final line = '\n'.allMatches(source.substring(0, m.start)).length + 1;
          broken.add('${f.path}:$line');
        }
      }
    }
    expect(broken, isEmpty);
  });
}
