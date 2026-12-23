import 'dart:convert';
import 'dart:io';
import 'package:eden/scripture.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final edition in ['KJV', 'WEB']) {
    test('$edition includes all chapters and supports search and navigation',
        () {
      final bible = Scripture(
          jsonDecode(File('assets/bible/$edition.json').readAsStringSync()));
      expect(bible.books.length, 66);
      expect(bible.books.keys.map(bible.count).reduce((a, b) => a + b), 1189);
      expect(bible.search('Psalm 23:2').single.label, 'Psalms 23:2');
      expect(bible.search('shepherd'), isNotEmpty);
      expect(bible.search('John 3:16').single.verse, 16);
      expect(bible.adjacent(bible.search('Genesis 50:1').single, 1)?.book,
          'Exodus');
      expect(bible.adjacent(bible.search('Revelation 22:1').single, 1), isNull);
    });
  }

  test('reader keeps verse, edition and text size across restart', () async {
    SharedPreferences.setMockInitialValues({});
    final state = ReaderState();
    await state.restore();
    state.open(state.bible!.search('Psalm 23:2').single);
    state.resize(2);
    await state.changeEdition('WEB');
    final restored = ReaderState();
    await restored.restore();
    expect(restored.current.label, 'Psalms 23:2');
    expect(restored.size, 24);
    expect(restored.edition, 'WEB');
  });
}
