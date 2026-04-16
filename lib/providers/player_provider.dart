import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import '../models/hymn.dart';
import '../models/service.dart';

enum PlaybackSection { intro, verse, postlude }

class PlaybackState {
  final bool isPlaying;
  final int currentHymnIndex;
  final PlaybackSection currentSection;
  final int currentVerse;
  final int totalVerses;
  final Duration position;
  final Duration duration;
  final List<ServiceHymn> hymns;

  const PlaybackState({
    this.isPlaying = false,
    this.currentHymnIndex = 0,
    this.currentSection = PlaybackSection.intro,
    this.currentVerse = 1,
    this.totalVerses = 1,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.hymns = const [],
  });

  PlaybackState copyWith({
    bool? isPlaying,
    int? currentHymnIndex,
    PlaybackSection? currentSection,
    int? currentVerse,
    int? totalVerses,
    Duration? position,
    Duration? duration,
    List<ServiceHymn>? hymns,
  }) {
    return PlaybackState(
      isPlaying: isPlaying ?? this.isPlaying,
      currentHymnIndex: currentHymnIndex ?? this.currentHymnIndex,
      currentSection: currentSection ?? this.currentSection,
      currentVerse: currentVerse ?? this.currentVerse,
      totalVerses: totalVerses ?? this.totalVerses,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      hymns: hymns ?? this.hymns,
    );
  }

  String get sectionLabel {
    switch (currentSection) {
      case PlaybackSection.intro:
        return 'Introduction';
      case PlaybackSection.verse:
        return 'Verse $currentVerse of $totalVerses';
      case PlaybackSection.postlude:
        return 'Postlude';
    }
  }

  bool get hasNext =>
      currentHymnIndex < hymns.length - 1 ||
      currentSection != PlaybackSection.postlude;
}

final playerProvider =
    StateNotifierProvider<PlayerNotifier, PlaybackState>((ref) {
  return PlayerNotifier();
});

class PlayerNotifier extends StateNotifier<PlaybackState> {
  final AudioPlayer _player = AudioPlayer();
  List<Hymn> _hymnCatalog = [];
  List<_QueueItem> _queue = [];
  int _queueIndex = 0;
  bool _actionInProgress = false;

  PlayerNotifier() : super(const PlaybackState()) {
    _player.playerStateStream.listen(_onPlayerStateChanged);
    _player.positionStream.listen((pos) {
      if (mounted) {
        state = state.copyWith(position: pos);
      }
    });
    _player.durationStream.listen((dur) {
      if (mounted) {
        state = state.copyWith(duration: dur ?? Duration.zero);
      }
    });
  }

  void setHymnCatalog(List<Hymn> catalog) {
    _hymnCatalog = catalog;
  }

  Hymn? _findHymn(int number) {
    try {
      return _hymnCatalog.firstWhere((h) => h.number == number);
    } catch (_) {
      return null;
    }
  }

  Future<void> loadService(List<ServiceHymn> serviceHymns) async {
    await _player.stop();
    _queue = [];
    _queueIndex = 0;

    // Build the playback queue
    for (int i = 0; i < serviceHymns.length; i++) {
      final sh = serviceHymns[i];
      final hymn = _findHymn(sh.hymnNumber);
      if (hymn == null) continue;

      if (sh.playIntro && hymn.hasIntro) {
        _queue.add(_QueueItem(
          hymnIndex: i,
          section: PlaybackSection.intro,
          verse: 0,
          totalVerses: sh.verseCount,
          assetPath: hymn.introAssetPath(),
        ));
      }

      for (int v = 1; v <= sh.verseCount; v++) {
        _queue.add(_QueueItem(
          hymnIndex: i,
          section: PlaybackSection.verse,
          verse: v,
          totalVerses: sh.verseCount,
          assetPath: hymn.verseAssetPath(),
        ));
      }

      if (sh.playPostlude && hymn.hasPostlude) {
        _queue.add(_QueueItem(
          hymnIndex: i,
          section: PlaybackSection.postlude,
          verse: 0,
          totalVerses: sh.verseCount,
          assetPath: hymn.postludeAssetPath(),
        ));
      }
    }

    state = state.copyWith(
      hymns: serviceHymns,
      currentHymnIndex: 0,
      isPlaying: false,
    );

    if (_queue.isNotEmpty) {
      await _loadQueueItem(0);
    }
  }

  Future<void> _loadQueueItem(int index) async {
    if (index >= _queue.length) return;
    _queueIndex = index;
    final item = _queue[index];

    await _player.setAsset(item.assetPath);

    state = state.copyWith(
      currentHymnIndex: item.hymnIndex,
      currentSection: item.section,
      currentVerse: item.verse,
      totalVerses: item.totalVerses,
    );
  }

  Future<void> play() async {
    state = state.copyWith(isPlaying: true);
    await _player.play();
  }

  Future<void> pause() async {
    state = state.copyWith(isPlaying: false);
    await _player.pause();
  }

  Future<void> togglePlayPause() async {
    // Guard against rapid taps causing state desync
    if (_actionInProgress) return;
    _actionInProgress = true;
    try {
      if (state.isPlaying) {
        await pause();
      } else {
        await play();
      }
    } finally {
      _actionInProgress = false;
    }
  }

  Future<void> skipToNextHymn() async {
    await _player.stop();
    // Find the next hymn index in the queue
    final currentHymnIdx = _queue[_queueIndex].hymnIndex;
    for (int i = _queueIndex + 1; i < _queue.length; i++) {
      if (_queue[i].hymnIndex != currentHymnIdx) {
        await _loadQueueItem(i);
        // Don't auto-play — wait for user to press play after hymn announcement
        state = state.copyWith(isPlaying: false);
        return;
      }
    }
    // No more hymns
    state = state.copyWith(isPlaying: false);
  }

  void _onPlayerStateChanged(PlayerState playerState) {
    if (playerState.processingState == ProcessingState.completed) {
      _onSectionCompleted();
    }
  }

  Future<void> _onSectionCompleted() async {
    if (_queueIndex + 1 >= _queue.length) {
      // Service complete
      state = state.copyWith(isPlaying: false);
      return;
    }

    final currentHymnIdx = _queue[_queueIndex].hymnIndex;
    final nextItem = _queue[_queueIndex + 1];

    await _loadQueueItem(_queueIndex + 1);

    if (nextItem.hymnIndex != currentHymnIdx) {
      // Moving to a different hymn — pause and wait for user to press play.
      // This gives time for the minister to announce the next hymn.
      state = state.copyWith(isPlaying: false);
    } else {
      // Same hymn, next section (e.g. intro → verse, verse → verse, verse → postlude)
      // Continue playing automatically.
      await play();
    }
  }

  Future<void> playHymnPreview(Hymn hymn) async {
    await _player.stop();
    _queue = [
      _QueueItem(
        hymnIndex: 0,
        section: PlaybackSection.verse,
        verse: 1,
        totalVerses: 1,
        assetPath: hymn.verseAssetPath(),
      ),
    ];
    _queueIndex = 0;
    await _player.setAsset(hymn.verseAssetPath());
    state = state.copyWith(
      isPlaying: true,
      currentHymnIndex: 0,
      currentSection: PlaybackSection.verse,
      currentVerse: 1,
      totalVerses: 1,
      hymns: [
        ServiceHymn(hymnNumber: hymn.number),
      ],
    );
    await _player.play();
  }

  Future<void> stop() async {
    await _player.stop();
    state = state.copyWith(isPlaying: false);
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }
}

class _QueueItem {
  final int hymnIndex;
  final PlaybackSection section;
  final int verse;
  final int totalVerses;
  final String assetPath;

  _QueueItem({
    required this.hymnIndex,
    required this.section,
    required this.verse,
    required this.totalVerses,
    required this.assetPath,
  });
}
