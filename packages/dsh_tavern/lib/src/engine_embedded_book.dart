part of 'engine.dart';

extension _EmbeddedBookImport on TavernEngine {
  // Called inside the existing library queue. Re-entering bindLorebooks here
  // would wait for the import itself.
  Future<void> _publishEmbeddedBook(StoredCharacter stored) async {
    final raw = stored.card.data['character_book'];
    if (raw is! Map<String, Object?>) return;
    final name = raw['name'];
    final copy = {...raw, if (name is! String || name.trim().isEmpty) 'name': stored.card.name};
    final WorldInfoBook book;
    try {
      book = WorldInfoBook.fromJson(id: 'import', source: WorldInfoSource.character, json: copy);
    } on FormatException {
      // Card inspection already reports malformed books and preserves the original.
      return;
    }
    if (book.entries.isEmpty) return;
    final id = '${stored.id}-${_directorHash(copy)}';
    final report = await assessImportAsync(
      kind: TavernImportKind.lorebook,
      document: copy,
      regexDiagnostics: await _checkWorldBookRegex(book),
      checkedAt: _clock().toUtc(),
    );
    await _bookOperation(() => _writeBookNow(id, copy, importReport: report, requireMissing: true));
    await _presetOperation(
      () => _setSettingsCaptured({
        'characterLorebooks': {
          stored.id: [id],
        },
      }),
    );
  }
}

// A pristine library copy follows edits and scripts on the original card.
// Once edited independently, the bound library version wins. Keep the old
// card identity for untouched books so timed effects survive across turns.
final _importedBookDigests = Expando<String>();
void _selectImportedBooks(List<WorldInfoBook> linked, List<WorldInfoBook> embedded) {
  if (linked.isEmpty || embedded.isEmpty) return;
  for (final card in embedded.toList()) {
    final prefix = '${card.id.split(':').first}-';
    final copy = linked.where((book) => book.id.startsWith(prefix) && book.id.length == prefix.length + 64).firstOrNull;
    if (copy == null) continue;
    final digest = _importedBookDigests[copy] ??= _directorHash(copy.raw);
    if (copy.id == '$prefix$digest') {
      linked.removeWhere((book) => book.id == copy.id);
    } else {
      embedded.remove(card);
    }
  }
}
