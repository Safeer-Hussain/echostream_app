import 'package:flutter_test/flutter_test.dart';
import 'package:echo_stream_app/core/utils/transcript_exporter.dart';
import 'package:echo_stream_app/domain/entities/audio_track.dart';
import 'package:echo_stream_app/domain/entities/timestamp_clip.dart';
import 'package:echo_stream_app/domain/entities/transcript_chapter.dart';

void main() {
  const sampleChapters = [
    TranscriptChapter(
      id: 'c1',
      trackId: 't1',
      title: 'Compiler SSA Form',
      startTimeSec: 0,
      endTimeSec: 180,
      summary: 'Phi node elimination and register allocation.',
    ),
    TranscriptChapter(
      id: 'c2',
      trackId: 't1',
      title: 'NEON Vectorization',
      startTimeSec: 180,
      endTimeSec: 420,
      summary: 'SIMD audio filtering pipelines on mobile hardware.',
    ),
  ];

  const sampleTrack = AudioTrack(
    id: 't1',
    title: 'Low-Latency Audio Compilers',
    artist: 'Dr. Sarah Lin',
    album: 'Systems Weekly',
    coverAsset: 'assets/images/ambient_architecture.png',
    durationSec: 600,
    genre: 'Systems & AI',
    sampleRate: '192kHz',
    bitDepth: '24-bit',
    format: 'FLAC',
    isLossless: true,
    isDownloaded: false,
    fileSizeMb: 48.0,
    isLiked: false,
    isCached: false,
    playbackProgressSec: 0,
    transcriptText: 'SSA makes dataflow explicit. SIMD instructions accelerate FIR filtering cleanly.',
    chapters: sampleChapters,
  );

  group('TranscriptExporter Unit Tests', () {
    test('formatTimestamp formats seconds and clamps negatives', () {
      expect(TranscriptExporter.formatTimestamp(0), '00:00');
      expect(TranscriptExporter.formatTimestamp(65), '01:05');
      expect(TranscriptExporter.formatTimestamp(605), '10:05');
      expect(TranscriptExporter.formatTimestamp(-10), '00:00');
    });

    test('filterChapters filters case-insensitively by title or summary', () {
      expect(TranscriptExporter.filterChapters(sampleChapters, '').length, 2);

      final titleMatch = TranscriptExporter.filterChapters(
        sampleChapters,
        'neon',
      );
      expect(titleMatch.length, 1);
      expect(titleMatch.first.id, 'c2');

      final summaryMatch = TranscriptExporter.filterChapters(
        sampleChapters,
        'register',
      );
      expect(summaryMatch.length, 1);
      expect(summaryMatch.first.id, 'c1');
    });

    test('extractMatchingSentences splits transcript and filters matches', () {
      final all = TranscriptExporter.extractMatchingSentences(
        sampleTrack.transcriptText,
        '',
      );
      expect(all.length, 2);

      final simd = TranscriptExporter.extractMatchingSentences(
        sampleTrack.transcriptText,
        'FIR',
      );
      expect(simd.length, 1);
      expect(simd.first, contains('FIR filtering'));
    });

    test('formatHighlightsAsMarkdown produces structured Markdown export', () {
      final clips = [
        const TimestampClip(
          id: 'clip_1',
          trackId: 't1',
          trackTitle: 'Low-Latency Audio Compilers',
          timestampSec: 125,
          noteText: 'Key insight on SIMD register pressure',
          createdAt: '2026-12-09 15:30',
        ),
      ];

      final md = TranscriptExporter.formatHighlightsAsMarkdown(
        sampleTrack,
        clips,
      );

      expect(md, contains('# Low-Latency Audio Compilers'));
      expect(md, contains('192kHz / 24-bit'));
      expect(md, contains('[02:05] Key insight on SIMD register pressure'));
      expect(md, contains('[03:00] **NEON Vectorization**'));
    });
  });
}
