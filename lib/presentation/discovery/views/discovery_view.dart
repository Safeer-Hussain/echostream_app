import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../domain/entities/audio_track.dart';
import '../../player/bloc/audio_player_bloc.dart';
import '../../vault/bloc/vault_bloc.dart';
import '../bloc/discovery_bloc.dart';

class DiscoveryView extends StatefulWidget {
  const DiscoveryView({super.key});

  @override
  State<DiscoveryView> createState() => _DiscoveryViewState();
}

class _DiscoveryViewState extends State<DiscoveryView> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _primaryScrollController = ScrollController();
  final ScrollController _secondaryScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    context.read<DiscoveryBloc>().add(LoadCatalogEvent());
    context.read<VaultBloc>().add(LoadVaultDataEvent());
  }

  @override
  void dispose() {
    _searchController.dispose();
    _primaryScrollController.dispose();
    _secondaryScrollController.dispose();
    super.dispose();
  }

  String _formatDuration(int sec) {
    final m = sec ~/ 60;
    final s = sec % 60;
    return '${m}m ${s > 0 ? '${s}s' : ''}';
  }

  void _handleVaultSync(
    BuildContext context,
    VaultState previous,
    VaultState current,
  ) {
    final discoveryBloc = context.read<DiscoveryBloc>();
    final prevIds = previous.downloadedTrackIds;
    final currIds = current.downloadedTrackIds;

    // Sync tracks newly marked downloaded (snackbar only when initiated via queue)
    for (final id in currIds.difference(prevIds)) {
      discoveryBloc.add(SyncTrackDownloadStatusEvent(id, true));
      if (previous.activeDownloads.containsKey(id)) {
        final match = current.downloadedTracks.where((t) => t.id == id);
        final title = match.isNotEmpty ? match.first.title : 'track';
        AppFeedback.showSuccess(
          context,
          'Saved "$title" to Offline Vault for lossless playback.',
        );
      }
    }

    // Sync tracks removed from offline vault or purged
    for (final id in prevIds.difference(currIds)) {
      discoveryBloc.add(SyncTrackDownloadStatusEvent(id, false));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final colorScheme = Theme.of(context).colorScheme;

    return BlocListener<AudioPlayerBloc, AudioPlayerState>(
      listenWhen: (previous, current) =>
          previous.currentTrack?.id == current.currentTrack?.id &&
          previous.currentTrack?.isLiked != current.currentTrack?.isLiked,
      listener: (context, current) {
        final track = current.currentTrack;
        if (track != null) {
          context.read<DiscoveryBloc>().add(
            SyncTrackLikeStatusEvent(track.id, track.isLiked),
          );
        }
      },
      child: _VaultTrackedDiscoveryBody(
        isLandscape: isLandscape,
        colorScheme: colorScheme,
        searchController: _searchController,
        primaryScrollController: _primaryScrollController,
        secondaryScrollController: _secondaryScrollController,
        formatDuration: _formatDuration,
        onVaultChanged: _handleVaultSync,
      ),
    );
  }
}

class _VaultTrackedDiscoveryBody extends StatefulWidget {
  final bool isLandscape;
  final ColorScheme colorScheme;
  final TextEditingController searchController;
  final ScrollController primaryScrollController;
  final ScrollController secondaryScrollController;
  final String Function(int) formatDuration;
  final void Function(BuildContext, VaultState, VaultState) onVaultChanged;

  const _VaultTrackedDiscoveryBody({
    required this.isLandscape,
    required this.colorScheme,
    required this.searchController,
    required this.primaryScrollController,
    required this.secondaryScrollController,
    required this.formatDuration,
    required this.onVaultChanged,
  });

  @override
  State<_VaultTrackedDiscoveryBody> createState() =>
      _VaultTrackedDiscoveryBodyState();
}

class _VaultTrackedDiscoveryBodyState
    extends State<_VaultTrackedDiscoveryBody> {
  VaultState? _previousVaultState;

  @override
  void initState() {
    super.initState();
    _previousVaultState = context.read<VaultBloc>().state;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = widget.colorScheme;

    return BlocConsumer<VaultBloc, VaultState>(
      listener: (context, currentVaultState) {
        final previous = _previousVaultState;
        _previousVaultState = currentVaultState;
        if (previous != null) {
          widget.onVaultChanged(context, previous, currentVaultState);
        }
      },
      builder: (context, vaultState) {
        return BlocBuilder<DiscoveryBloc, DiscoveryState>(
          builder: (context, state) {
            final tracks = state.tracks;

            if (widget.isLandscape) {
              // Two-pane master-detail layout for 360dp landscape safe
              return Row(
                children: [
                  // Left Pane: Search, Filter Chips & Active Vault Queue
                  Expanded(
                    flex: 5,
                    child: SingleChildScrollView(
                      controller: widget.primaryScrollController,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12.0,
                        vertical: 8.0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildSearchField(context, state),
                          const SizedBox(height: 8.0),
                          if (vaultState.activeDownloads.isNotEmpty) ...[
                            _buildActiveDownloadQueueBanner(
                              context,
                              vaultState,
                              compact: true,
                            ),
                            const SizedBox(height: 8.0),
                          ],
                          Text(
                            'Acoustic Genres & Labs',
                            style: TextStyle(
                              fontSize: 12.0,
                              fontWeight: FontWeight.w700,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 6.0),
                          Wrap(
                            spacing: 6.0,
                            runSpacing: 6.0,
                            children: AppConstants.catalogGenres.map((genre) {
                              final isSelected = state.selectedGenre == genre;
                              return ChoiceChip(
                                label: Text(
                                  genre,
                                  style: TextStyle(
                                    fontSize: 11.0,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: isSelected
                                        ? colorScheme.onPrimary
                                        : colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                selected: isSelected,
                                selectedColor: colorScheme.primary,
                                backgroundColor: colorScheme.surfaceContainer,
                                side: BorderSide(
                                  color: isSelected
                                      ? colorScheme.primary
                                      : colorScheme.outlineVariant,
                                ),
                                onSelected: (_) {
                                  context.read<DiscoveryBloc>().add(
                                    SelectGenreFilterEvent(genre),
                                  );
                                },
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 12.0),
                          Container(
                            padding: const EdgeInsets.all(10.0),
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainer,
                              borderRadius: BorderRadius.circular(10.0),
                              border: Border.all(
                                color: colorScheme.outlineVariant,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Catalog Index',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: colorScheme.primary,
                                  ),
                                ),
                                const SizedBox(height: 4.0),
                                Text(
                                  '${tracks.length} lossless sessions indexed • ${vaultState.downloadedTracks.length} offline in Vault.',
                                  style: TextStyle(
                                    fontSize: 11.0,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  VerticalDivider(
                    width: 1.0,
                    color: colorScheme.outlineVariant,
                  ),
                  // Right Pane: Tracks List
                  Expanded(
                    flex: 7,
                    child: tracks.isEmpty
                        ? Center(
                            child: Text(
                              'No lossless sessions found.',
                              style: TextStyle(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          )
                        : ListView.builder(
                            controller: widget.secondaryScrollController,
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12.0,
                              vertical: 8.0,
                            ),
                            itemCount: tracks.length,
                            itemBuilder: (context, index) {
                              return _buildTrackCard(
                                context,
                                tracks[index],
                                vaultState,
                              );
                            },
                          ),
                  ),
                ],
              );
            }

            // Portrait Layout
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 8.0),
                  child: _buildSearchField(context, state),
                ),
                if (vaultState.activeDownloads.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 8.0),
                    child: _buildActiveDownloadQueueBanner(
                      context,
                      vaultState,
                      compact: false,
                    ),
                  ),
                SizedBox(
                  height: 38.0,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    itemCount: AppConstants.catalogGenres.length,
                    separatorBuilder: (context, i) =>
                        const SizedBox(width: 8.0),
                    itemBuilder: (context, index) {
                      final genre = AppConstants.catalogGenres[index];
                      final isSelected = state.selectedGenre == genre;
                      return ChoiceChip(
                        label: Text(
                          genre,
                          style: TextStyle(
                            fontSize: 12.0,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isSelected
                                ? colorScheme.onPrimary
                                : colorScheme.onSurfaceVariant,
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: colorScheme.primary,
                        backgroundColor: colorScheme.surfaceContainer,
                        side: BorderSide(
                          color: isSelected
                              ? colorScheme.primary
                              : colorScheme.outlineVariant,
                        ),
                        onSelected: (_) {
                          context.read<DiscoveryBloc>().add(
                            SelectGenreFilterEvent(genre),
                          );
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8.0),
                Expanded(
                  child: tracks.isEmpty
                      ? Center(
                          child: Text(
                            'No lossless sessions found for "${state.selectedGenre}".',
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        )
                      : ListView.builder(
                          controller: widget.primaryScrollController,
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16.0,
                            vertical: 8.0,
                          ),
                          itemCount: tracks.length,
                          itemBuilder: (context, index) {
                            return _buildTrackCard(
                              context,
                              tracks[index],
                              vaultState,
                            );
                          },
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildActiveDownloadQueueBanner(
    BuildContext context,
    VaultState vaultState, {
    required bool compact,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final count = vaultState.activeDownloads.length;
    final avgProgress = vaultState.averageDownloadProgress;
    final percent = (avgProgress * 100).round();

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10.0 : 12.0,
        vertical: compact ? 8.0 : 10.0,
      ),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: colorScheme.primary.withOpacity(0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                Icons.downloading_rounded,
                size: 16.0,
                color: colorScheme.onPrimaryContainer,
              ),
              const SizedBox(width: 6.0),
              Expanded(
                child: Text(
                  'Offline Vault Queue ($count active)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 11.0 : 12.0,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
              Text(
                '$percent%',
                style: TextStyle(
                  fontSize: compact ? 11.0 : 12.0,
                  fontWeight: FontWeight.w800,
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6.0),
          LinearProgressIndicator(
            value: avgProgress.clamp(0.02, 1.0),
            minHeight: 4.0,
            borderRadius: BorderRadius.circular(2.0),
            backgroundColor: colorScheme.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation<Color>(colorScheme.primary),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField(BuildContext context, DiscoveryState state) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasQuery =
        state.searchQuery.isNotEmpty || widget.searchController.text.isNotEmpty;

    return TextField(
      controller: widget.searchController,
      style: TextStyle(fontSize: 13.5, color: colorScheme.onSurface),
      decoration: InputDecoration(
        hintText: 'Search 24+ engineering sessions, topics...',
        hintStyle: TextStyle(
          fontSize: 13.0,
          color: colorScheme.onSurfaceVariant,
        ),
        prefixIcon: Icon(
          Icons.search_rounded,
          color: colorScheme.onSurfaceVariant,
          size: 20.0,
        ),
        suffixIcon: hasQuery
            ? IconButton(
                icon: const Icon(Icons.clear_rounded, size: 18.0),
                tooltip: 'Clear search',
                onPressed: () {
                  widget.searchController.clear();
                  context.read<DiscoveryBloc>().add(
                    const SearchCatalogEvent(''),
                  );
                },
              )
            : null,
        filled: true,
        fillColor: colorScheme.surfaceContainer,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14.0,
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
      onChanged: (val) {
        context.read<DiscoveryBloc>().add(SearchCatalogEvent(val));
      },
    );
  }

  Widget _buildTrackCard(
    BuildContext context,
    AudioTrack track,
    VaultState vaultState,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final activeProgress = vaultState.activeDownloads[track.id];
    final isDownloading = activeProgress != null;
    final isOffline =
        track.isDownloaded || vaultState.downloadedTrackIds.contains(track.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 10.0),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12.0,
            vertical: 6.0,
          ),
          leading: ClipRRect(
            borderRadius: BorderRadius.circular(10.0),
            child: Image.asset(
              track.coverAsset,
              width: 52.0,
              height: 52.0,
              fit: BoxFit.cover,
              errorBuilder: (ctx, err, stack) => Container(
                width: 52.0,
                height: 52.0,
                color: colorScheme.surfaceContainerHighest,
                child: Icon(
                  Icons.headset_rounded,
                  color: colorScheme.primary,
                  size: 26.0,
                ),
              ),
            ),
          ),
          title: Text(
            track.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurface,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4.0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5.0,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(4.0),
                  ),
                  child: Text(
                    track.sampleRate,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
                const SizedBox(width: 6.0),
                Expanded(
                  child: Text(
                    '${track.artist} • ${widget.formatDuration(track.durationSec)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDownloadControl(
                context,
                track: track,
                isDownloading: isDownloading,
                progress: activeProgress ?? 0.0,
                isOffline: isOffline,
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                tooltip: track.isLiked ? 'Remove favorite' : 'Favorite track',
                icon: Icon(
                  track.isLiked
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: track.isLiked
                      ? colorScheme.error
                      : colorScheme.onSurfaceVariant,
                  size: 20.0,
                ),
                onPressed: () {
                  final nextLiked = !track.isLiked;
                  context.read<DiscoveryBloc>().add(
                    ToggleLikeTrackEvent(track.id),
                  );
                  context.read<AudioPlayerBloc>().add(
                    SyncCurrentTrackLikeEvent(track.id, nextLiked),
                  );
                },
              ),
            ],
          ),
          onTap: () {
            context.read<AudioPlayerBloc>().add(LoadTrackEvent(track));
          },
        ),
      ),
    );
  }

  Widget _buildDownloadControl(
    BuildContext context, {
    required AudioTrack track,
    required bool isDownloading,
    required double progress,
    required bool isOffline,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final vaultBloc = context.read<VaultBloc>();

    if (isDownloading) {
      final percent = (progress * 100).round();
      return IconButton(
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
        tooltip: 'Cancel download ($percent%)',
        icon: SizedBox(
          width: 22.0,
          height: 22.0,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircularProgressIndicator(
                value: progress.clamp(0.05, 1.0),
                strokeWidth: 2.5,
                backgroundColor: colorScheme.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation<Color>(colorScheme.primary),
              ),
              Icon(Icons.close_rounded, size: 11.0, color: colorScheme.primary),
            ],
          ),
        ),
        onPressed: () {
          vaultBloc.add(CancelDownloadEvent(track.id));
          AppFeedback.showInfo(
            context,
            'Cancelled offline download for "${track.title}".',
          );
        },
      );
    }

    if (isOffline) {
      return IconButton(
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
        tooltip: 'Remove from Offline Vault',
        icon: Icon(
          Icons.download_done_rounded,
          color: colorScheme.primary,
          size: 20.0,
        ),
        onPressed: () {
          vaultBloc.add(RemoveDownloadedTrackEvent(track.id));
          AppFeedback.showInfo(
            context,
            'Removed "${track.title}" from Offline Vault.',
          );
        },
      );
    }

    return IconButton(
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
      tooltip: 'Download for offline playback',
      icon: Icon(
        Icons.download_for_offline_outlined,
        color: colorScheme.onSurfaceVariant,
        size: 20.0,
      ),
      onPressed: () {
        vaultBloc.add(StartDownloadTrackEvent(track));
        AppFeedback.showInfo(
          context,
          'Downloading "${track.title}" (${track.fileSizeMb} MB) to Vault...',
        );
      },
    );
  }
}
