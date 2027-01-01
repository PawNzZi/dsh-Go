import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dsh_tavern/dsh_tavern.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../packages/dsh_tavern/test/support/t24_engine_harness.dart' show t24Card, t24Preset;

void main() {
  test('embedded constant lore is bound, listed and sent once after switching channels', () async {
    final root = await Directory.systemTemp.createTemp('tavern-lore-');
    final requests = <http.Request>[];
    final engine = await TavernEngine.openDirectory(
      root,
      modelClient: TavernModelClient(
        clientFactory: () => MockClient((req) async {
          requests.add(req);
          return http.Response(
            '{"choices":[{"message":{"role":"assistant","content":"ok"},"finish_reason":"stop"}]}',
            200,
          );
        }),
      ),
    );
    addTearDown(() async {
      await engine.close();
      await root.delete(recursive: true);
    });
    await engine.setPreset(ChatPreset({...t24Preset().raw, 'stream_openai': false, 'openai_max_context': 16384}));
    final card = jsonDecode(utf8.decode(t24Card()));
    card['data']['character_book'] = {
      'name': 'World',
      'entries': [
        {
          'id': 0,
          'keys': [],
          'constant': true,
          'enabled': true,
          'content': 'UNIQUE_WORLD_INFO',
          'insertion_order': 100,
          'position': 'before_char',
          'use_regex': true,
          'extensions': {'position': 0},
        },
      ],
    };
    final character = await engine.importCard(Uint8List.fromList(utf8.encode(jsonEncode(card))));
    expect((await engine.listLorebooks()).single.entryCount, 1);
    final chat = await engine.createChat(character.id);
    for (final id in ['first', 'second', 'first']) {
      engine.configure(
        TavernModelConfig(
          apiKey: () async => 'token-$id',
          baseUrl: 'https://$id.invalid/v1',
          model: 'model-$id',
          deepseek: false,
        ),
      );
      final events = await engine.send(chat, 'hi').toList();
      expect(events.whereType<TavernTurnFailed>().map((e) => e.kind), isEmpty);
      final req = requests.last;
      expect(req.url.host, '$id.invalid');
      expect(req.headers['Authorization'], 'Bearer token-$id');
      expect('UNIQUE_WORLD_INFO'.allMatches(req.body).length, 1);
    }
  });
}
