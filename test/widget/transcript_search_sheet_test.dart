import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:echo_stream_app/core/services/service_locator.dart';
import 'package:echo_stream_app/domain/entities/timestamp_clip.dart';
import 'package:echo_stream_app/domain/repositories/audio_repository.dart';
import 'package:echo_stream_app/presentation/player/views/widgets/chapter_timeline_sheet.dart';

import '../mocks/test_harness.dart';

void main() {
  setUp(() async {
    await initTestServiceLocator();
  });

  group('Transcript Search & Clip Manager Widget Tests', () {
    testWidgets(
      '21. Filters chapters/transcript and manages saved clips without overflow',
      (tester) async {
        final audioRepo = getIt<AudioRepository>();
        final track = (await audioRepo.getTracks()).first;
        await audioRepo.saveTimestampClip(
          TimestampClip(
            id: 'clip_widget_1',
            trackId: track.id,
            trackTitle: track.title,
            timestampSec: 95,
            noteText: 'Key takeaway on SSA optimization',
            createdAt: '2026-12-09 15:30',
          ),
        );

        int? seekedSec;

        tester.view.physicalSize = const Size(800, 360);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          createTestWidget(
            child: Scaffold(
              body: ChapterTimelineSheet(
                track: track,
                currentPositionSec: 95,
                onSeek: (sec) => seekedSec = sec,
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('Chapters, Transcript & Clips'), findsOneWidget);
        expect(find.text('Saved Clips (1)'), findsOneWidget);

        // Filter transcript with non-matching keyword
        await tester.enterText(find.byType(TextField), 'zzznonexistent');
        await tester.pump();
        expect(
          find.text('No matching chapters or transcript lines found.'),
          findsOneWidget,
        );

        // Clear filter and switch to Saved Clips tab
        await tester.tap(find.text('Clear Filter'));
        await tester.pump();

        await tester.tap(find.text('Saved Clips (1)'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('Key takeaway on SSA optimization'), findsOneWidget);
        expect(find.text('01:35'), findsOneWidget);

        // Tap clip to seek
        await tester.tap(find.text('Key takeaway on SSA optimization'));
        await tester.pump();
        expect(seekedSec, 95);

        expect(tester.takeException(), isNull);
      },
    );
  });
}
