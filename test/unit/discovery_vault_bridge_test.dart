import 'package:flutter_test/flutter_test.dart';
import 'package:echo_stream_app/presentation/discovery/bloc/discovery_bloc.dart';
import 'package:echo_stream_app/presentation/vault/bloc/vault_bloc.dart';

import '../mocks/mock_repositories.dart';

void main() {
  late MockAudioRepository mockAudioRepo;
  late DiscoveryBloc discoveryBloc;
  late VaultBloc vaultBloc;

  setUp(() {
    mockAudioRepo = MockAudioRepository();
    discoveryBloc = DiscoveryBloc(audioRepository: mockAudioRepo);
    vaultBloc = VaultBloc(audioRepository: mockAudioRepo);
  });

  tearDown(() async {
    await discoveryBloc.close();
    await vaultBloc.close();
  });

  group('DiscoveryBloc & VaultBloc Download Bridge Unit Tests', () {
    test('ToggleLikeTrackEvent updates immutable state and persists', () async {
      discoveryBloc.add(LoadCatalogEvent());
      await Future.delayed(const Duration(milliseconds: 30));

      final targetId = mockAudioRepo.tracks.first.id;
      expect(discoveryBloc.state.tracks.first.isLiked, false);

      discoveryBloc.add(ToggleLikeTrackEvent(targetId));
      await Future.delayed(const Duration(milliseconds: 30));

      expect(discoveryBloc.state.tracks.first.isLiked, true);
      expect(mockAudioRepo.tracks.first.isLiked, true);
    });

    test(
      'SyncTrackDownloadStatusEvent and SyncTrackLikeStatusEvent sync state',
      () async {
        discoveryBloc.add(LoadCatalogEvent());
        await Future.delayed(const Duration(milliseconds: 30));

        final targetId = mockAudioRepo.tracks.first.id;
        discoveryBloc.add(SyncTrackDownloadStatusEvent(targetId, true));
        discoveryBloc.add(SyncTrackLikeStatusEvent(targetId, true));
        await Future.delayed(const Duration(milliseconds: 30));

        expect(discoveryBloc.state.tracks.first.isDownloaded, true);
        expect(discoveryBloc.state.tracks.first.isLiked, true);
      },
    );

    test('VaultBloc starts, cancels, and completes offline download', () async {
      final track = mockAudioRepo.tracks.first;

      vaultBloc.add(StartDownloadTrackEvent(track));
      await Future.delayed(const Duration(milliseconds: 30));
      expect(vaultBloc.state.activeDownloads.containsKey(track.id), true);

      vaultBloc.add(CancelDownloadEvent(track.id));
      await Future.delayed(const Duration(milliseconds: 30));
      expect(vaultBloc.state.activeDownloads.containsKey(track.id), false);
      expect(mockAudioRepo.tracks.first.isDownloaded, false);

      vaultBloc.add(StartDownloadTrackEvent(track));
      await Future.delayed(const Duration(milliseconds: 30));
      vaultBloc.add(DownloadProgressTickEvent(track.id, 1.0));
      await Future.delayed(const Duration(milliseconds: 40));

      expect(vaultBloc.state.activeDownloads.isEmpty, true);
      expect(vaultBloc.state.downloadedTrackIds.contains(track.id), true);
      expect(vaultBloc.state.totalStorageMb, track.fileSizeMb);
      expect(mockAudioRepo.tracks.first.isDownloaded, true);
    });

    test('VaultBloc removes single offline track and cancels timers on purge', () async {
      final track = mockAudioRepo.tracks.first;

      vaultBloc.add(StartDownloadTrackEvent(track));
      await Future.delayed(const Duration(milliseconds: 30));
      vaultBloc.add(DownloadProgressTickEvent(track.id, 1.0));
      await Future.delayed(const Duration(milliseconds: 40));
      expect(vaultBloc.state.downloadedTracks.length, 1);

      vaultBloc.add(RemoveDownloadedTrackEvent(track.id));
      await Future.delayed(const Duration(milliseconds: 40));
      expect(vaultBloc.state.downloadedTracks, isEmpty);
      expect(vaultBloc.state.totalStorageMb, 0.0);
      expect(mockAudioRepo.tracks.first.isDownloaded, false);

      // Start a download then purge immediately; activeDownloads clears cleanly
      vaultBloc.add(StartDownloadTrackEvent(track));
      await Future.delayed(const Duration(milliseconds: 30));
      vaultBloc.add(PurgeCacheEvent());
      await Future.delayed(const Duration(milliseconds: 40));
      expect(vaultBloc.state.activeDownloads, isEmpty);
      expect(vaultBloc.state.downloadedTracks, isEmpty);
    });
  });
}
