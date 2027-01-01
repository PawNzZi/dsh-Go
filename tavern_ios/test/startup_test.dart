import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tavern/main.dart';
import 'package:tavern/shared/l10n/l10n.dart';
import 'package:tavern/shared/tavern/tavern_preview.dart';
import 'package:tavern/shared/tavern/tavern_provider.dart';
import 'package:tavern/shared/tavern/tavern_settings.dart';
import 'package:tavern/shared/ui/modes/mode_switch.dart';
import 'package:tavern/shared/ui/tavern/tavern_home_page.dart';

void main() {
  testWidgets('standalone launch and model settings require no host', (tester) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    tester.view.physicalSize = const Size(1200, 2500);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    Future<void> waitFor(Finder widget) async {
      for (var i = 0; i < 65 && widget.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(widget, findsWidgets);
      await tester.pump(const Duration(milliseconds: 500));
    }

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          standaloneTavernProvider.overrideWithValue(true),
          tavernProvider.overrideWith((ref) => PreviewTavern(tick: Duration.zero)),
        ],
        child: const TavernApp(),
      ),
    );
    await waitFor(find.byType(TavernHomePage));
    expect(find.byType(ModeKey), findsNothing);
    final back = find.byTooltip(appL10n.commonBack);
    expect(back, findsNothing);
    expect(find.byKey(const ValueKey('tavern-import')), findsOneWidget);
    await tester.tap(find.text(appL10n.tavernSectionMe).first);
    final channels = find.byKey(const ValueKey('tavern-channel'));
    await waitFor(channels);
    expect(back, findsNothing);
    await tester.tap(channels);
    final add = find.byKey(const ValueKey('tavern-channel-add'));
    await waitFor(add);
    expect(back, findsOneWidget);
    await tester.tap(back);
    await waitFor(channels);
    expect(back, findsNothing);
    await tester.tap(channels);
    await waitFor(add);
    await tester.tap(add);
    await waitFor(find.byKey(const ValueKey('tavern-channel-base-url')));
  });
}
