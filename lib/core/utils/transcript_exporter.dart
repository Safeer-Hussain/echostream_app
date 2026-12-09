import '../../domain/entities/audio_track.dart';
import '../../domain/entities/timestamp_clip.dart';
import '../../domain/entities/transcript_chapter.dart';

/// Shared pure-Dart helpers for formatting playback timestamps, searching
/// synchronized chapters/transcripts, and exporting Markdown highlights.
class TranscriptExporter {
  const TranscriptExporter._();

  /// Formats [seconds] into an `MM:SS` playback timestamp string.
  static String formatTimestamp(int seconds) {
    final clamped = seconds < 0 ? 0 : seconds;
    final mins = clamped ~/ 60;
    final secs = clamped % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  /// Filters [chapters] whose title or summary matches [query] case-insensitively.
  static List<TranscriptChapter> filterChapters(
    List<TranscriptChapter> chapters,
    String query,
  ) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) {
      return List<TranscriptChapter>.from(chapters);
    }
    return chapters.where((chapter) {
      return chapter.title.toLowerCase().contains(normalized) ||
          chapter.summary.toLowerCase().contains(normalized);
    }).toList();
  }

  /// Splits [transcriptText] into individual sentences and returns matches for [query].
  static List<String> extractMatchingSentences(
    String transcriptText,
    String query,
  ) {
    final trimmedText = transcriptText.trim();
    if (trimmedText.isEmpty) return const [];

    final sentences = trimmedText
        .split(RegExp(r'(?<=[.!?])\s+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) {
      return sentences;
    }

    return sentences
        .where((sentence) => sentence.toLowerCase().contains(normalized))
        .toList();
  }

  /// Exports [track] chapters and saved [clips] into a formatted Markdown study note.
  static String formatHighlightsAsMarkdown(
    AudioTrack track,
    List<TimestampClip> clips,
  ) {
    final buffer = StringBuffer()
      ..writeln('# ${track.title}')
      ..writeln('Artist: ${track.artist} | Album: ${track.album}')
      ..writeln(
        'Audio Spec: ${track.format} (${track.sampleRate} / ${track.bitDepth})',
      )
      ..writeln();

    if (clips.isNotEmpty) {
      buffer.writeln('## Saved Timestamp Insights (${clips.length})');
      for (final clip in clips) {
        final ts = formatTimestamp(clip.timestampSec);
        buffer.writeln('- [$ts] ${clip.noteText} (Saved ${clip.createdAt})');
      }
      buffer.writeln();
    }

    if (track.chapters.isNotEmpty) {
      buffer.writeln('## Synchronized Chapters (${track.chapters.length})');
      for (final chapter in track.chapters) {
        final startTs = formatTimestamp(chapter.startTimeSec);
        buffer.writeln('- [$startTs] **${chapter.title}**: ${chapter.summary}');
      }
      buffer.writeln();
    }

    if (track.transcriptText.trim().isNotEmpty) {
      buffer
        ..writeln('## Transcript Excerpt')
        ..writeln(track.transcriptText.trim());
    }

    return buffer.toString().trimRight();
  }
}
