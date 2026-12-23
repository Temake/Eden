import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef Passage = ({String book, int chapter, int verse});

extension Reference on Passage {
  String get label => '$book $chapter:$verse';
}

class Scripture {
  final Map<String, dynamic> books;
  Scripture(this.books);

  static Future<Scripture> load(String edition) async {
    final source = await rootBundle.loadString('assets/bible/$edition.json');
    final bible = Scripture(jsonDecode(source) as Map<String, dynamic>);
    if (bible.books.length != 66) throw const FormatException('Missing books');
    return bible;
  }

  int count(String book) => (books[book] as List).length;
  Map<String, dynamic> verses(String book, int chapter) =>
      books[book][chapter - 1] as Map<String, dynamic>;
  String text(Passage p) => verses(p.book, p.chapter)['${p.verse}'] as String;

  Passage nearest(Passage target) {
    final numbers = verses(target.book, target.chapter).keys.map(int.parse);
    final verse = numbers.reduce(
        (a, b) => (a - target.verse).abs() <= (b - target.verse).abs() ? a : b);
    return (book: target.book, chapter: target.chapter, verse: verse);
  }

  Passage? adjacent(Passage p, int direction) {
    final names = books.keys.toList();
    var book = p.book;
    var chapter = p.chapter + direction;
    if (chapter == 0 || chapter > count(book)) {
      final index = names.indexOf(book) + direction;
      if (index < 0 || index >= names.length) return null;
      book = names[index];
      chapter = direction > 0 ? 1 : count(book);
    }
    return (
      book: book,
      chapter: chapter,
      verse: int.parse(verses(book, chapter).keys.first)
    );
  }

  Iterable<Passage> search(String input) sync* {
    final query = input.trim().toLowerCase();
    if (query.isEmpty) return;
    final reference = RegExp(r'^(.+?)\s+(\d+)(?::(\d+))?$').firstMatch(query);
    for (final book in books.keys) {
      if (reference != null &&
          book.toLowerCase() != reference[1] &&
          !(book == 'Psalms' && reference[1] == 'psalm')) continue;
      for (int chapter = 1; chapter <= count(book); chapter++) {
        if (reference != null && chapter != int.tryParse(reference[2]!))
          continue;
        for (final entry in verses(book, chapter).entries) {
          if (reference != null) {
            if (reference[3] != null && entry.key != reference[3]) continue;
          } else if (!(entry.value as String).toLowerCase().contains(query)) {
            continue;
          }
          yield (book: book, chapter: chapter, verse: int.parse(entry.key));
        }
      }
    }
  }
}

class ReaderState {
  Scripture? bible;
  Passage current = (book: 'Psalms', chapter: 23, verse: 1);
  SharedPreferences? preferences;
  String edition = 'KJV';
  double size = 22;
  bool loading = true;
  String? notice;

  Future<void> restore() async {
    try {
      preferences = await SharedPreferences.getInstance();
    } on PlatformException {
      preferences = null;
    } on MissingPluginException {
      preferences = null;
    }
    size = (preferences?.getDouble('fontSize') ?? 22).clamp(16, 36).toDouble();
    final preferred =
        preferences?.getString('edition') == 'WEB' ? 'WEB' : 'KJV';
    await changeEdition(preferred);
    if (bible == null) {
      await changeEdition(preferred == 'KJV' ? 'WEB' : 'KJV');
      if (bible != null)
        notice = '$preferred is unavailable. Opened $edition instead.';
    }
    final saved = preferences?.getString('passage');
    if (saved != null && bible != null) {
      final matches = bible!.search(saved);
      if (matches.isNotEmpty) current = matches.first;
    }
  }

  Future<void> changeEdition(String value) async {
    loading = true;
    notice = null;
    try {
      final next = await Scripture.load(value);
      final match = next.nearest(current);
      if (match != current)
        notice = 'Verse numbering differs. Opened ${match.label}.';
      current = match;
      bible = next;
      edition = value;
      preferences?.setString('edition', value);
    } catch (_) {
      notice = 'Could not open $value.';
    } finally {
      loading = false;
    }
  }

  void open(Passage passage) {
    current = passage;
    notice = null;
    preferences?.setString('passage', current.label);
  }

  void resize(int change) {
    size = (size + change).clamp(16, 36).toDouble();
    preferences?.setDouble('fontSize', size);
  }
}
