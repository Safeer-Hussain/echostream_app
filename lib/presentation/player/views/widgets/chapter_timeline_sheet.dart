import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/app_feedback.dart';
import '../../../../core/utils/transcript_exporter.dart';
import '../../../../domain/entities/audio_track.dart';
import '../../../../domain/entities/timestamp_clip.dart';
import '../../bloc/audio_player_bloc.dart';

class ChapterTimelineSheet extends StatefulWidget {
  final AudioTrack track;
  final int currentPositionSec;
  final ValueChanged<int> onSeek;

  const ChapterTimelineSheet({
    super.key,
    required this.track,
    required this.currentPositionSec,
    required this.onSeek,
  });

  @override
  State<ChapterTimelineSheet> createState() => _ChapterTimelineSheetState();
}

class _ChapterTimelineSheetState extends State<ChapterTimelineSheet> {
  final TextEditingController _searchController = TextEditingController();
  int _selectedSection = 0;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    context.read<AudioPlayerBloc>().add(LoadTrackClipsEvent(widget.track.id));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: BlocBuilder<AudioPlayerBloc, AudioPlayerState>(
          builder: (context, state) {
            final clips = state.trackClips;

            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.symmetric(
                horizontal: 20.0,
                vertical: 16.0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 36.0,
                      height: 4.0,
                      decoration: BoxDecoration(
                        color: colorScheme.outlineVariant,
                        borderRadius: BorderRadius.circular(2.0),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14.0),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Chapters, Transcript & Clips',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16.0,
                            fontWeight: FontWeight.w700,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8.0),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: Icon(
                          Icons.copy_all_rounded,
                          size: 16.0,
                          color: colorScheme.primary,
                        ),
                        label: Text(
                          'Export MD',
                          style: TextStyle(
                            fontSize: 12.0,
                            fontWeight: FontWeight.w700,
                            color: colorScheme.primary,
                          ),
                        ),
                        onPressed: () {
                          final markdown =
                              TranscriptExporter.formatHighlightsAsMarkdown(
                                widget.track,
                                clips,
                              );
                          Clipboard.setData(ClipboardData(text: markdown));
                          AppFeedback.showSuccess(
                            context,
                            'Exported chapters & ${clips.length} clips as Markdown.',
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10.0),
                  _buildSectionToggle(context, clips.length),
                  const SizedBox(height: 14.0),
                  if (_selectedSection == 0)
                    _buildChaptersAndSearchSection(context)
                  else
                    _buildSavedClipsSection(context, clips),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSectionToggle(BuildContext context, int clipCount) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(4.0),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildTogglePill(
              context,
              index: 0,
              icon: Icons.manage_search_rounded,
              label: 'Chapters (${widget.track.chapters.length})',
            ),
          ),
          const SizedBox(width: 4.0),
          Expanded(
            child: _buildTogglePill(
              context,
              index: 1,
              icon: Icons.bookmarks_outlined,
              label: 'Saved Clips ($clipCount)',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTogglePill(
    BuildContext context, {
    required int index,
    required IconData icon,
    required String label,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final isSelected = _selectedSection == index;

    return InkWell(
      onTap: () {
        setState(() {
          _selectedSection = index;
        });
      },
      borderRadius: BorderRadius.circular(9.0),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 10.0),
        decoration: BoxDecoration(
          color: isSelected ? colorScheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(9.0),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16.0,
              color: isSelected
                  ? colorScheme.onPrimary
                  : colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 6.0),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.0,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: isSelected
                      ? colorScheme.onPrimary
                      : colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChaptersAndSearchSection(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final filteredChapters = TranscriptExporter.filterChapters(
      widget.track.chapters,
      _searchQuery,
    );
    final matchingSentences = TranscriptExporter.extractMatchingSentences(
      widget.track.transcriptText,
      _searchQuery,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _searchController,
          style: TextStyle(fontSize: 13.0, color: colorScheme.onSurface),
          decoration: InputDecoration(
            hintText: 'Search chapters or transcript keywords...',
            hintStyle: TextStyle(
              fontSize: 12.5,
              color: colorScheme.onSurfaceVariant,
            ),
            prefixIcon: Icon(
              Icons.search_rounded,
              size: 18.0,
              color: colorScheme.onSurfaceVariant,
            ),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear_rounded, size: 18.0),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {
                        _searchQuery = '';
                      });
                    },
                  )
                : null,
            filled: true,
            fillColor: colorScheme.surfaceContainer,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12.0,
              vertical: 8.0,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: BorderSide(color: colorScheme.outlineVariant),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: BorderSide(color: colorScheme.outlineVariant),
            ),
          ),
          onChanged: (value) {
            setState(() {
              _searchQuery = value;
            });
          },
        ),
        const SizedBox(height: 12.0),
        if (filteredChapters.isEmpty && matchingSentences.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20.0),
            child: Column(
              children: [
                Text(
                  'No matching chapters or transcript lines found.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                if (_searchQuery.isNotEmpty) ...[
                  const SizedBox(height: 8.0),
                  TextButton(
                    onPressed: () {
                      _searchController.clear();
                      setState(() {
                        _searchQuery = '';
                      });
                    },
                    child: const Text('Clear Filter'),
                  ),
                ],
              ],
            ),
          )
        else ...[
          if (filteredChapters.isNotEmpty)
            ...filteredChapters.map((chapter) {
              final isActive =
                  widget.currentPositionSec >= chapter.startTimeSec &&
                  widget.currentPositionSec < chapter.endTimeSec;

              return Container(
                margin: const EdgeInsets.only(bottom: 10.0),
                decoration: BoxDecoration(
                  color: isActive
                      ? colorScheme.primaryContainer.withOpacity(0.3)
                      : colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(12.0),
                  border: Border.all(
                    color: isActive
                        ? colorScheme.primary
                        : colorScheme.outlineVariant,
                    width: isActive ? 1.5 : 1.0,
                  ),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14.0,
                      vertical: 4.0,
                    ),
                    leading: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8.0,
                        vertical: 4.0,
                      ),
                      decoration: BoxDecoration(
                        color: isActive
                            ? colorScheme.primary
                            : colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(6.0),
                      ),
                      child: Text(
                        TranscriptExporter.formatTimestamp(
                          chapter.startTimeSec,
                        ),
                        style: TextStyle(
                          fontSize: 11.0,
                          fontWeight: FontWeight.w700,
                          color: isActive
                              ? colorScheme.onPrimary
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    title: _buildHighlightedText(
                      context,
                      text: chapter.title,
                      query: _searchQuery,
                      baseStyle: TextStyle(
                        fontSize: 13.5,
                        fontWeight: isActive
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: isActive
                            ? colorScheme.primary
                            : colorScheme.onSurface,
                      ),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: _buildHighlightedText(
                        context,
                        text: chapter.summary,
                        query: _searchQuery,
                        baseStyle: TextStyle(
                          fontSize: 12.0,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    trailing: Icon(
                      isActive
                          ? Icons.volume_up_rounded
                          : Icons.play_arrow_rounded,
                      color: isActive
                          ? colorScheme.primary
                          : colorScheme.onSurfaceVariant,
                      size: 20.0,
                    ),
                    onTap: () {
                      widget.onSeek(chapter.startTimeSec);
                      Navigator.of(context).pop();
                    },
                  ),
                ),
              );
            }),
          if (matchingSentences.isNotEmpty) ...[
            const SizedBox(height: 8.0),
            Container(
              padding: const EdgeInsets.all(12.0),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest.withOpacity(0.5),
                borderRadius: BorderRadius.circular(10.0),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _searchQuery.trim().isEmpty
                            ? 'Live Episode Transcript Excerpt'
                            : 'Transcript Matches (${matchingSentences.length})',
                        style: TextStyle(
                          fontSize: 12.0,
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8.0),
                  ...matchingSentences.map(
                    (sentence) => Padding(
                      padding: const EdgeInsets.only(bottom: 6.0),
                      child: _buildHighlightedText(
                        context,
                        text: sentence,
                        query: _searchQuery,
                        baseStyle: TextStyle(
                          fontSize: 12.0,
                          height: 1.45,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildSavedClipsSection(
    BuildContext context,
    List<TimestampClip> clips,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final bloc = context.read<AudioPlayerBloc>();

    if (clips.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 28.0, horizontal: 16.0),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(color: colorScheme.outlineVariant),
        ),
        child: Column(
          children: [
            Icon(
              Icons.bookmark_border_rounded,
              size: 36.0,
              color: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 10.0),
            Text(
              'No Timestamp Insights Saved Yet',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4.0),
            Text(
              'Use "Clip Insight" on the Player Deck to bookmark timestamps into SQLite.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.0,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: clips.map((clip) {
        final tsLabel = TranscriptExporter.formatTimestamp(clip.timestampSec);
        return Container(
          margin: const EdgeInsets.only(bottom: 10.0),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(color: colorScheme.outlineVariant),
          ),
          child: Material(
            color: Colors.transparent,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14.0,
                vertical: 4.0,
              ),
              leading: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8.0,
                  vertical: 4.0,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(6.0),
                ),
                child: Text(
                  tsLabel,
                  style: TextStyle(
                    fontSize: 11.0,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSecondaryContainer,
                  ),
                ),
              ),
              title: Text(
                clip.noteText,
                style: TextStyle(
                  fontSize: 13.0,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 3.0),
                child: Text(
                  'Saved ${clip.createdAt}',
                  style: TextStyle(
                    fontSize: 11.0,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              trailing: IconButton(
                icon: Icon(
                  Icons.delete_outline_rounded,
                  size: 18.0,
                  color: colorScheme.error,
                ),
                tooltip: 'Delete clip',
                onPressed: () {
                  bloc.add(DeleteTimestampClipEvent(clip.id));
                  AppFeedback.showInfo(
                    context,
                    'Removed timestamp clip [$tsLabel].',
                  );
                },
              ),
              onTap: () {
                widget.onSeek(clip.timestampSec);
                Navigator.of(context).pop();
                AppFeedback.showInfo(
                  context,
                  'Jumped to saved clip [$tsLabel].',
                );
              },
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildHighlightedText(
    BuildContext context, {
    required String text,
    required String query,
    required TextStyle baseStyle,
  }) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return Text(text, style: baseStyle);
    }

    final lowerText = text.toLowerCase();
    final lowerQuery = trimmed.toLowerCase();
    final colorScheme = Theme.of(context).colorScheme;
    final spans = <TextSpan>[];
    int start = 0;

    while (true) {
      final matchIndex = lowerText.indexOf(lowerQuery, start);
      if (matchIndex == -1) {
        if (start < text.length) {
          spans.add(TextSpan(text: text.substring(start), style: baseStyle));
        }
        break;
      }

      if (matchIndex > start) {
        spans.add(
          TextSpan(text: text.substring(start, matchIndex), style: baseStyle),
        );
      }

      final matchEnd = matchIndex + trimmed.length;
      spans.add(
        TextSpan(
          text: text.substring(matchIndex, matchEnd),
          style: baseStyle.copyWith(
            fontWeight: FontWeight.w800,
            color: colorScheme.onPrimaryContainer,
            backgroundColor: colorScheme.primaryContainer,
          ),
        ),
      );
      start = matchEnd;
    }

    return RichText(text: TextSpan(children: spans));
  }
}
