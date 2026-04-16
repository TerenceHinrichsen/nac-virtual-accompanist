import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/hymn.dart';
import '../models/service.dart';
import '../providers/hymn_provider.dart';
import '../providers/service_provider.dart';
import 'hymn_browser_screen.dart';
import 'service_player_screen.dart';

class ServiceBuilderScreen extends ConsumerStatefulWidget {
  final ServiceConfig service;

  const ServiceBuilderScreen({super.key, required this.service});

  @override
  ConsumerState<ServiceBuilderScreen> createState() =>
      _ServiceBuilderScreenState();
}

class _ServiceBuilderScreenState extends ConsumerState<ServiceBuilderScreen> {
  late ServiceConfig _service;

  @override
  void initState() {
    super.initState();
    _service = widget.service;
  }

  Future<void> _save() async {
    await ref.read(serviceListProvider.notifier).updateService(_service);
  }

  void _addHymn(Hymn hymn) {
    setState(() {
      _service.hymns.add(ServiceHymn(
        hymnNumber: hymn.number,
        verseCount: 1,
      ));
    });
    _save();
  }

  void _removeHymn(int index) {
    setState(() {
      _service.hymns.removeAt(index);
    });
    _save();
  }

  void _reorderHymn(int oldIndex, int newIndex) {
    setState(() {
      if (newIndex > oldIndex) newIndex--;
      final item = _service.hymns.removeAt(oldIndex);
      _service.hymns.insert(newIndex, item);
    });
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_service.name),
        backgroundColor: theme.colorScheme.primaryContainer,
        actions: [
          if (_service.hymns.isNotEmpty)
            FilledButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        ServicePlayerScreen(service: _service),
                  ),
                );
              },
              icon: const Icon(Icons.play_arrow),
              label: const Text('Play'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: _service.hymns.isEmpty
          ? _buildEmptyState(theme)
          : _buildHymnList(theme),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => HymnBrowserScreen(
                onHymnSelected: _addHymn,
              ),
            ),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Hymn'),
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.playlist_add,
            size: 64,
            color: theme.colorScheme.outlineVariant,
          ),
          const SizedBox(height: 16),
          Text(
            'No hymns added yet',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Tap "Add Hymn" to start building the service',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.outline,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHymnList(ThemeData theme) {
    return ReorderableListView.builder(
      padding: const EdgeInsets.only(bottom: 80),
      itemCount: _service.hymns.length,
      onReorder: _reorderHymn,
      itemBuilder: (context, index) {
        final serviceHymn = _service.hymns[index];
        return _ServiceHymnCard(
          key: ValueKey('${serviceHymn.hymnNumber}_$index'),
          index: index,
          serviceHymn: serviceHymn,
          ref: ref,
          onChanged: () {
            setState(() {});
            _save();
          },
          onRemove: () => _removeHymn(index),
        );
      },
    );
  }
}

class _ServiceHymnCard extends StatelessWidget {
  final int index;
  final ServiceHymn serviceHymn;
  final WidgetRef ref;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  const _ServiceHymnCard({
    super.key,
    required this.index,
    required this.serviceHymn,
    required this.ref,
    required this.onChanged,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final hymn = ref.watch(hymnByNumberProvider(serviceHymn.hymnNumber));
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hymn header
            Row(
              children: [
                // Drag handle
                ReorderableDragStartListener(
                  index: index,
                  child: Icon(
                    Icons.drag_handle,
                    color: theme.colorScheme.outline,
                  ),
                ),
                const SizedBox(width: 8),
                // Hymn number badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${serviceHymn.hymnNumber}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Title
                Expanded(
                  child: Text(
                    hymn?.title ?? 'Hymn ${serviceHymn.hymnNumber}',
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                // Remove button
                IconButton(
                  icon: Icon(
                    Icons.close,
                    size: 20,
                    color: theme.colorScheme.error,
                  ),
                  onPressed: onRemove,
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Section toggles
            Row(
              children: [
                const SizedBox(width: 40), // align with title
                // Introduction checkbox
                _SectionCheckbox(
                  label: 'Intro',
                  value: serviceHymn.playIntro,
                  onChanged: (val) {
                    serviceHymn.playIntro = val ?? true;
                    onChanged();
                  },
                ),
                const SizedBox(width: 16),
                // Verse counter
                _VerseCounter(
                  count: serviceHymn.verseCount,
                  maxVerses: hymn?.maxVerses ?? 6,
                  onChanged: (count) {
                    serviceHymn.verseCount = count;
                    onChanged();
                  },
                ),
                const SizedBox(width: 16),
                // Postlude checkbox
                _SectionCheckbox(
                  label: 'Postlude',
                  value: serviceHymn.playPostlude,
                  onChanged: (val) {
                    serviceHymn.playPostlude = val ?? true;
                    onChanged();
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCheckbox extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool?> onChanged;

  const _SectionCheckbox({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 24,
          width: 24,
          child: Checkbox(
            value: value,
            onChanged: onChanged,
          ),
        ),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _VerseCounter extends StatelessWidget {
  final int count;
  final int maxVerses;
  final ValueChanged<int> onChanged;

  const _VerseCounter({
    required this.count,
    required this.maxVerses,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Verses:', style: theme.textTheme.bodySmall),
        const SizedBox(width: 4),
        InkWell(
          onTap: count > 1 ? () => onChanged(count - 1) : null,
          child: Icon(
            Icons.remove_circle_outline,
            size: 20,
            color:
                count > 1 ? theme.colorScheme.primary : theme.colorScheme.outline,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            '$count',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        InkWell(
          onTap: count < maxVerses ? () => onChanged(count + 1) : null,
          child: Icon(
            Icons.add_circle_outline,
            size: 20,
            color: count < maxVerses
                ? theme.colorScheme.primary
                : theme.colorScheme.outline,
          ),
        ),
      ],
    );
  }
}
