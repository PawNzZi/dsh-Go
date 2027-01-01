import 'dart:convert';

import 'package:dsh_tavern/dsh_tavern.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tavern/shared/tavern/tavern_channels.dart';
import 'package:tavern/shared/tavern/tavern_provider.dart';
import 'package:tavern/shared/tavern/tavern_settings.dart';

class _Vault implements TavernChannelKeys {
  final keys = <String, String>{};
  final headers = <String, Map<String, String>>{};
  bool locked = false;

  @override
  Future<String?> read(String id) async => locked ? null : keys[id];

  @override
  Future<void> write(String id, String key) async => keys[id] = key;

  @override
  Future<Map<String, String>> readHeaders(String id) async => locked ? {} : headers[id] ?? {};

  @override
  Future<void> writeHeaders(String id, Map<String, String> value) async => headers[id] = value;

  @override
  Future<void> delete(String id) async {
    keys.remove(id);
    headers.remove(id);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('model discovery, chat, switching, cold start and key rotation stay on the selected channel', () async {
    SharedPreferences.setMockInitialValues({});
    final vault = _Vault();
    ProviderContainer open() {
      final result = ProviderContainer(
        overrides: [tavernChannelKeysProvider.overrideWithValue(TavernSessionKeys(vault))],
      );
      addTearDown(result.dispose);
      return result;
    }

    var container = open();
    TavernSettingsController controller() => container.read(tavernSettingsProvider.notifier);
    TavernModelConfig config() => tavernModelConfig(
      container.read(tavernSettingsProvider),
      appKey: () => 'unused',
      keys: container.read(tavernChannelKeysProvider),
    );
    TavernChannel channel(String id) => TavernChannel(
      id: id,
      name: id,
      model: 'model-$id',
      baseUrl: 'https://$id.invalid/v1',
      headers: {'X-Channel': id, 'authorization': 'unused'},
    );
    for (final id in ['a', 'b']) {
      await controller().saveChannel(channel(id), key: ' Bearer token-$id ');
    }
    await controller().setAuxiliary('b');
    Future<void> send(String id, String token) async {
      final chosen = config();
      var count = 0;
      final client = MockClient((req) async {
        count++;
        expect(req.url.host, '$id.invalid');
        expect(req.headers['Authorization'], 'Bearer $token');
        expect(req.headers['X-Channel'], id);
        if (req.method == 'GET') {
          expect(req.url.path, '/v1/models');
          return http.Response('{"data":[{"id":"model-$id"}]}', 200);
        }
        expect(req.url.path, '/v1/chat/completions');
        expect(jsonDecode(req.body)['model'], 'model-$id');
        return http.Response(
          '{"choices":[{"message":{"role":"assistant","content":"ok"},"finish_reason":"stop"}]}',
          200,
        );
      });
      await fetchTavernModels(chosen.baseUrl, await chosen.apiKey(), headers: chosen.headers, client: client);
      await TavernModelClient(clientFactory: () => client)
          .generate(config: chosen, body: {'stream': false, 'messages': []}, cancellation: ModelCancellation())
          .drain<void>();
      expect(count, 2);
    }

    vault.locked = true;
    for (final id in ['a', 'b', 'a']) {
      await controller().setChannel(id);
      await send(id, 'token-$id');
      expect(await config().auxiliary!.apiKey(), 'token-b');
    }
    container = open();
    await controller().setAuxiliary('b');
    expect(container.read(tavernSettingsProvider).activeChannel!.id, 'a');
    await expectLater(config().apiKey(), throwsA(isA<TavernModelException>()));
    vault.locked = false;
    await controller().recoverHeaders();
    await send('a', 'token-a');
    await controller().saveChannel(channel('a'), key: 'rotated');
    await send('a', 'rotated');
    await controller().deleteChannel('a');
    expect(await container.read(tavernChannelKeysProvider).read('a'), isNull);
    expect((await SharedPreferences.getInstance()).getString('tavern.channels'), isNot(contains('token-')));
  });
}
