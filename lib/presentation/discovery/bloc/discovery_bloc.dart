import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/audio_track.dart';
import '../../../domain/repositories/audio_repository.dart';

// Events
abstract class DiscoveryEvent extends Equatable {
  const DiscoveryEvent();
  @override
  List<Object?> get props => [];
}

class LoadCatalogEvent extends DiscoveryEvent {}

class SelectGenreFilterEvent extends DiscoveryEvent {
  final String genre;
  const SelectGenreFilterEvent(this.genre);
  @override
  List<Object?> get props => [genre];
}

class SearchCatalogEvent extends DiscoveryEvent {
  final String query;
  const SearchCatalogEvent(this.query);
  @override
  List<Object?> get props => [query];
}

class ToggleLikeTrackEvent extends DiscoveryEvent {
  final String trackId;
  const ToggleLikeTrackEvent(this.trackId);
  @override
  List<Object?> get props => [trackId];
}

class SyncTrackLikeStatusEvent extends DiscoveryEvent {
  final String trackId;
  final bool isLiked;
  const SyncTrackLikeStatusEvent(this.trackId, this.isLiked);
  @override
  List<Object?> get props => [trackId, isLiked];
}

class SyncTrackDownloadStatusEvent extends DiscoveryEvent {
  final String trackId;
  final bool isDownloaded;
  const SyncTrackDownloadStatusEvent(this.trackId, this.isDownloaded);
  @override
  List<Object?> get props => [trackId, isDownloaded];
}

// State
class DiscoveryState extends Equatable {
  final List<AudioTrack> tracks;
  final String selectedGenre;
  final String searchQuery;
  final bool isLoading;
  final String? errorMessage;

  const DiscoveryState({
    this.tracks = const [],
    this.selectedGenre = 'All',
    this.searchQuery = '',
    this.isLoading = false,
    this.errorMessage,
  });

  DiscoveryState copyWith({
    List<AudioTrack>? tracks,
    String? selectedGenre,
    String? searchQuery,
    bool? isLoading,
    String? errorMessage,
  }) {
    return DiscoveryState(
      tracks: tracks ?? this.tracks,
      selectedGenre: selectedGenre ?? this.selectedGenre,
      searchQuery: searchQuery ?? this.searchQuery,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    tracks,
    selectedGenre,
    searchQuery,
    isLoading,
    errorMessage,
  ];
}

// BLoC
class DiscoveryBloc extends Bloc<DiscoveryEvent, DiscoveryState> {
  final AudioRepository _audioRepository;

  DiscoveryBloc({required AudioRepository audioRepository})
    : _audioRepository = audioRepository,
      super(const DiscoveryState()) {
    on<LoadCatalogEvent>(_onLoadCatalog);
    on<SelectGenreFilterEvent>(_onSelectGenreFilter);
    on<SearchCatalogEvent>(_onSearchCatalog);
    on<ToggleLikeTrackEvent>(_onToggleLikeTrack);
    on<SyncTrackLikeStatusEvent>(_onSyncTrackLikeStatus);
    on<SyncTrackDownloadStatusEvent>(_onSyncTrackDownloadStatus);
  }

  Future<void> _onLoadCatalog(
    LoadCatalogEvent event,
    Emitter<DiscoveryState> emit,
  ) async {
    emit(state.copyWith(isLoading: true));
    try {
      final tracks = await _audioRepository.getTracks(
        genreQuery: state.selectedGenre,
        searchQuery: state.searchQuery,
      );
      emit(state.copyWith(tracks: tracks, isLoading: false));
    } catch (e) {
      emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
    }
  }

  Future<void> _onSelectGenreFilter(
    SelectGenreFilterEvent event,
    Emitter<DiscoveryState> emit,
  ) async {
    emit(state.copyWith(selectedGenre: event.genre, isLoading: true));
    try {
      final tracks = await _audioRepository.getTracks(
        genreQuery: event.genre,
        searchQuery: state.searchQuery,
      );
      emit(state.copyWith(tracks: tracks, isLoading: false));
    } catch (e) {
      emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
    }
  }

  Future<void> _onSearchCatalog(
    SearchCatalogEvent event,
    Emitter<DiscoveryState> emit,
  ) async {
    emit(state.copyWith(searchQuery: event.query, isLoading: true));
    try {
      final tracks = await _audioRepository.getTracks(
        genreQuery: state.selectedGenre,
        searchQuery: event.query,
      );
      emit(state.copyWith(tracks: tracks, isLoading: false));
    } catch (e) {
      emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
    }
  }

  Future<void> _onToggleLikeTrack(
    ToggleLikeTrackEvent event,
    Emitter<DiscoveryState> emit,
  ) async {
    final idx = state.tracks.indexWhere((t) => t.id == event.trackId);
    if (idx != -1) {
      final updated = List<AudioTrack>.from(state.tracks);
      final target = updated[idx];
      updated[idx] = target.copyWith(isLiked: !target.isLiked);
      emit(state.copyWith(tracks: updated));
    }
    await _audioRepository.toggleLikeTrack(event.trackId);
  }

  void _onSyncTrackLikeStatus(
    SyncTrackLikeStatusEvent event,
    Emitter<DiscoveryState> emit,
  ) {
    final idx = state.tracks.indexWhere((t) => t.id == event.trackId);
    if (idx == -1 || state.tracks[idx].isLiked == event.isLiked) return;

    final updated = List<AudioTrack>.from(state.tracks);
    updated[idx] = updated[idx].copyWith(isLiked: event.isLiked);
    emit(state.copyWith(tracks: updated));
  }

  void _onSyncTrackDownloadStatus(
    SyncTrackDownloadStatusEvent event,
    Emitter<DiscoveryState> emit,
  ) {
    final idx = state.tracks.indexWhere((t) => t.id == event.trackId);
    if (idx == -1 || state.tracks[idx].isDownloaded == event.isDownloaded) {
      return;
    }

    final updated = List<AudioTrack>.from(state.tracks);
    updated[idx] = updated[idx].copyWith(isDownloaded: event.isDownloaded);
    emit(state.copyWith(tracks: updated));
  }
}
