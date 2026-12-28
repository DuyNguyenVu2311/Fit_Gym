import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the app's own fonts, so that text widths are the real ones.
Future<void> loadAppFonts() async {
  for (final MapEntry(key: family, value: weights) in const {
    'BeVietnamPro': ['Regular', 'Medium', 'SemiBold'],
    'BarlowCondensed': ['SemiBold'],
  }.entries) {
    final loader = FontLoader(family);
    for (final weight in weights) {
      final bytes = File('assets/fonts/$family-$weight.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
}

/// Every text on screen that is drawn with "…" or loses its last lines.
Set<String> cutTexts(WidgetTester tester) {
  final cut = <String>{};
  void visit(RenderObject object) {
    if (object is RenderParagraph &&
        object.hasSize &&
        object.didExceedMaxLines) {
      cut.add(object.text.toPlainText());
    }
    object.visitChildren(visit);
  }

  tester.binding.renderViews.forEach(visit);
  return cut;
}
