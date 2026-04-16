import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/service.dart';
import '../providers/hymn_provider.dart';
import '../providers/player_provider.dart';

class ServicePlayerScreen extends ConsumerStatefulWidget {
  final ServiceConfig service;

  const ServicePlayerScreen({super.key, required this.service});

  @override
  ConsumerState<ServicePlayerScreen> createState() =>
      _ServicePlayerScreenState();
}

class _ServicePlayerScreenState extends ConsumerState<ServicePlayerScreen> {
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    // Load the service into the player after the first frame
    WidgetsBinding.instance.addPostFrameCallback((_) => _initPlayer());
  }

  Future<void> _initPlayer() async {
    final catalogAsync = ref.read(hymnCatalogProvider);
    final catalog = catalogAsync.valueOrNull;
    if (catalog != null) {
      final notifier = ref.read(playerProvider.notifier);
      notifier.setHymnCatalog(catalog);
      await notifier.loadService(widget.service.hymns);
      setState(() => _initialized = true);
    }
  }

  late final PlayerNotifier _playerNotifier;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _playerNotifier = ref.read(playerProvider.notifier);
  }

  @override
  void dispose() {
    // Stop playback when leaving the screen
    // Use the cached notifier reference since ref is not safe in dispose
    _playerNotifier.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final playback = ref.watch(playerProvider);
    final theme = Theme.of(context);

    final currentHymn = playback.hymns.isNotEmpty &&
            playback.currentHymnIndex < playback.hymns.length
        ? playback.hymns[playback.currentHymnIndex]
        : null;

    final hymnInfo = currentHymn != null
        ? ref.watch(hymnByNumberProvider(currentHymn.hymnNumber))
        : null;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: Text(widget.service.name),
        backgroundColor: theme.colorScheme.primaryContainer,
      ),
      body: !_initialized
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                const Spacer(flex: 1),

                // Current hymn display
                if (hymnInfo != null) ...[
                  Text(
                    'Hymn ${hymnInfo.number}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      hymnInfo.title,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  if (hymnInfo.titleAf.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      hymnInfo.titleAf,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ],

                const SizedBox(height: 24),

                // Section indicator
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    playback.sectionLabel,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.onSecondaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),

                const SizedBox(height: 32),

                // Progress bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    children: [
                      LinearProgressIndicator(
                        value: playback.duration.inMilliseconds > 0
                            ? playback.position.inMilliseconds /
                                playback.duration.inMilliseconds
                            : 0,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formatDuration(playback.position),
                            style: theme.textTheme.bodySmall,
                          ),
                          Text(
                            _formatDuration(playback.duration),
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Playback controls
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Skip to next hymn
                    IconButton(
                      icon: const Icon(Icons.skip_next),
                      iconSize: 36,
                      onPressed: () {
                        ref.read(playerProvider.notifier).skipToNextHymn();
                      },
                      tooltip: 'Next Hymn',
                    ),
                    const SizedBox(width: 24),
                    // Play/Pause button (large)
                    SizedBox(
                      width: 80,
                      height: 80,
                      child: FilledButton(
                        onPressed: () {
                          ref.read(playerProvider.notifier).togglePlayPause();
                        },
                        style: FilledButton.styleFrom(
                          shape: const CircleBorder(),
                          padding: EdgeInsets.zero,
                        ),
                        child: Icon(
                          playback.isPlaying
                              ? Icons.pause
                              : Icons.play_arrow,
                          size: 48,
                        ),
                      ),
                    ),
                    const SizedBox(width: 24),
                    // Stop
                    IconButton(
                      icon: const Icon(Icons.stop),
                      iconSize: 36,
                      onPressed: () {
                        ref.read(playerProvider.notifier).stop();
                      },
                      tooltip: 'Stop',
                    ),
                  ],
                ),

                const Spacer(flex: 1),

                // Upcoming hymns
                if (widget.service.hymns.length > 1) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Service Order',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: 120,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: widget.service.hymns.length,
                      itemBuilder: (context, index) {
                        final sh = widget.service.hymns[index];
                        final hymn = ref
                            .watch(hymnByNumberProvider(sh.hymnNumber));
                        final isCurrent =
                            index == playback.currentHymnIndex;

                        return Container(
                          width: 140,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          child: Card(
                            color: isCurrent
                                ? theme.colorScheme.primaryContainer
                                : null,
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Hymn ${sh.hymnNumber}',
                                    style: theme.textTheme.labelSmall
                                        ?.copyWith(
                                      color: isCurrent
                                          ? theme.colorScheme.primary
                                          : theme.colorScheme
                                              .onSurfaceVariant,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    hymn?.title ?? '—',
                                    style: theme.textTheme.bodySmall,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const Spacer(),
                                  Text(
                                    '${sh.verseCount}v${sh.playIntro ? ' +I' : ''}${sh.playPostlude ? ' +P' : ''}',
                                    style: theme.textTheme.labelSmall
                                        ?.copyWith(
                                      color: theme
                                          .colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ],
            ),
    );
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}
