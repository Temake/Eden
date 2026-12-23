import 'package:material_ui/material_ui.dart';
import 'scripture.dart';

class PassagePicker extends StatefulWidget {
  const PassagePicker(this.bible, this.initial, {super.key});
  final Scripture bible;
  final Passage initial;

  @override
  State<PassagePicker> createState() => _PassagePickerState();
}

class _PassagePickerState extends State<PassagePicker> {
  late String book = widget.initial.book;
  late int chapter = widget.initial.chapter;
  List<Passage>? matches;

  @override
  Widget build(BuildContext context) {
    final bible = widget.bible;
    final results = matches;
    return Scaffold(
      appBar: AppBar(title: const Text('Choose a passage')),
      body: SafeArea(
          child: Center(
              child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: 1 + (results?.length ?? 0),
          itemBuilder: (context, index) {
            if (index > 0) {
              final p = results![index - 1];
              return ListTile(
                title: Text(p.label),
                subtitle: Text(bible.text(p),
                    maxLines: 3, overflow: TextOverflow.ellipsis),
                onTap: () => Navigator.pop(context, p),
              );
            }
            return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    decoration: const InputDecoration(
                      labelText: 'Search words or a passage',
                      hintText: 'Still waters or John 3:16',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (value) => setState(() => matches =
                        value.trim().isEmpty
                            ? null
                            : bible.search(value).toList()),
                  ),
                  const SizedBox(height: 16),
                  if (results != null)
                    Text(results.isEmpty
                        ? 'No results. Try a shorter phrase.'
                        : '${results.length} results')
                  else ...[
                    DropdownButton<String>(
                      isExpanded: true,
                      value: book,
                      items: [
                        for (final name in bible.books.keys)
                          DropdownMenuItem(value: name, child: Text(name))
                      ],
                      onChanged: (value) => setState(() {
                        book = value!;
                        chapter = 1;
                      }),
                    ),
                    DropdownButton<int>(
                      isExpanded: true,
                      value: chapter,
                      items: [
                        for (int i = 1; i <= bible.count(book); i++)
                          DropdownMenuItem(value: i, child: Text('Chapter $i'))
                      ],
                      onChanged: (value) => setState(() => chapter = value!),
                    ),
                    const SizedBox(height: 12),
                    const Text('Verse'),
                    Wrap(spacing: 6, runSpacing: 6, children: [
                      for (final verse in bible.verses(book, chapter).keys)
                        OutlinedButton(
                          onPressed: () => Navigator.pop(context, (
                            book: book,
                            chapter: chapter,
                            verse: int.parse(verse)
                          )),
                          child: Text(verse),
                        ),
                    ]),
                  ],
                ]);
          },
        ),
      ))),
    );
  }
}
