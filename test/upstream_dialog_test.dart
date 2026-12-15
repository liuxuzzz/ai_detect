import 'package:aijiance/data.dart';
import 'package:aijiance/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'channel models and reasoning levels can be edited independently',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      Upstream? saved;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  saved = await showDialog<Upstream>(
                    context: context,
                    builder: (_) =>
                        UpstreamDialog(id: 'channel', initial: saved),
                  );
                },
                child: const Text('打开渠道'),
              ),
            ),
          ),
        ),
      );
      Future<void> click(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      final id = find.byKey(const ValueKey('model-id'));
      final levels = find.byKey(const ValueKey('model-levels'));
      await click(find.text('打开渠道'));
      await tester.enterText(find.byKey(const ValueKey('channel-name')), '中转');
      await tester.enterText(
        find.widgetWithText(TextField, 'Base URL'),
        'https://example.test',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'API Key'),
        'test-key',
      );
      await click(find.text('添加模型'));
      await tester.enterText(id, 'deepseek-chat');
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(levels).controller!.text,
        contains('max'),
      );
      await click(find.text('最大 (max)'));
      await click(find.text('确定'));
      await click(find.text('添加模型'));
      await tester.enterText(id, 'relay-model');
      await tester.enterText(levels, 'turbo， custom-v1, turbo');
      await click(find.text('确定'));
      await click(find.byType(Radio<String>).last);
      await click(find.text('保存'));
      expect(saved!.selectedModel, 'relay-model');
      expect(saved!.reasoningLevels['relay-model'], ['turbo', 'custom-v1']);
      expect(saved!.reasoningLevels['deepseek-chat'], isNot(contains('max')));

      await click(find.text('打开渠道'));
      await click(find.byKey(const ValueKey('edit-model-relay-model')));
      await tester.enterText(id, 'deepseek-chat');
      await click(find.text('确定'));
      expect(find.text('该渠道已包含此模型'), findsOneWidget);
      await tester.enterText(id, 'relay-v2');
      await tester.enterText(levels, 'turbo\ncustom-v2');
      await click(find.text('确定'));
      await click(find.byKey(const ValueKey('remove-model-deepseek-chat')));
      await click(find.text('保存'));
      expect(saved!.models, ['relay-v2']);
      expect(saved!.selectedModel, 'relay-v2');
      expect(saved!.reasoningLevels, {
        'relay-v2': ['turbo', 'custom-v2'],
      });
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'channel dialog validates proxy ports and restores saved SOCKS5 settings',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      Upstream upstream = const Upstream(
        id: 'u',
        name: '渠道',
        baseUrl: 'https://relay.test/v1',
        apiKey: 'key',
        models: ['model'],
        selectedModel: 'model',
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  final result = await showDialog<Upstream>(
                    context: context,
                    builder: (_) =>
                        UpstreamDialog(id: upstream.id, initial: upstream),
                  );
                  if (result != null) upstream = result;
                },
                child: const Text('打开渠道'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('打开渠道'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('channel-proxy-type')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('SOCKS5').last);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('channel-proxy-host')))
            .controller!
            .text,
        '127.0.0.1',
      );
      await tester.enterText(
        find.byKey(const ValueKey('channel-proxy-port')),
        '0',
      );
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();
      expect(find.byType(UpstreamDialog), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('channel-proxy-port')),
        '1081',
      );
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();
      expect(upstream.proxy.type, 'socks5');
      expect(upstream.proxy.port, 1081);
      await tester.tap(find.text('打开渠道'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('channel-proxy-port')))
            .controller!
            .text,
        '1081',
      );
      expect(find.text('SOCKS5'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
