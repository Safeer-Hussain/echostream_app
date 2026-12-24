import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:echo_stream_app/presentation/discovery/views/discovery_view.dart';
import 'package:echo_stream_app/presentation/vault/views/vault_view.dart';

import '../mocks/test_harness.dart';

void main() {
  setUp(() async {
    await initTestServiceLocator();
  });

  group('Discovery Quick-Download Bridge Widget Tests', () {
    testWidgets(
      '22. Quick-download shows live queue banner, toggles like, and syncs Vault cleanly',
      (tester) async {
        tester.view.physicalSize = const Size(800, 360);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          createTestWidget(child: const Scaffold(body: DiscoveryView())),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('Systems & Compilers Test'), findsOneWidget);
        expect(
          find.byIcon(Icons.download_for_offline_outlined),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.favorite_border_rounded), findsOneWidget);

        // Toggle favorite directly on the track card
        await tester.tap(find.byIcon(Icons.favorite_border_rounded));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);

        // Start offline download and verify live queue banner appears
        await tester.tap(find.byIcon(Icons.download_for_offline_outlined));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('Offline Vault Queue (1 active)'), findsOneWidget);

        // Cancel active download before timer leaks in widget teardown
        await tester.tap(find.byTooltip('Cancel download (5%)'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('Offline Vault Queue (1 active)'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '23. VaultView renders without overflow when offline vault is empty',
      (tester) async {
        tester.view.physicalSize = const Size(800, 360);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          createTestWidget(child: const Scaffold(body: VaultView())),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('Your Offline Vault is Empty'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
