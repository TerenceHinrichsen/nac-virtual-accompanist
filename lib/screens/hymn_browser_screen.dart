import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/hymn.dart';
import '../providers/hymn_provider.dart';
import '../providers/player_provider.dart';

class HymnBrowserScreen extends ConsumerStatefulWidget {
  final void Function(Hymn)? onHymnSelected;

  const HymnBrowserScreen({super.key, this.onHymnSelected});

  @override
  ConsumerState<HymnBrowserScreen> createState() => _HymnBrowserScreenState();
}

class _HymnBrowserScreenState extends ConsumerState<HymnBrowserScreen> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final catalogAsync = ref.watch(hymnCatalogProvider);
    final theme = Theme.of(context);
    final isSelectionMode = widget.onHymnSelected != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isSelectionMode ? 'Select a Hymn' : 'Hymn Browser'),
        backgroundColor: theme.colorScheme.primaryContainer,
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search by number or title...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
              ),
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
          ),

          // Hymn list
          Expanded(
            child: catalogAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => Center(child: Text('Error: $err')),
              data: (hymns) {
                final filtered = _filterHymns(hymns);
                return ListView.builder(
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final hymn = filtered[index];
                    return _HymnListTile(
                      hymn: hymn,
                      onTap: isSelectionMode
                          ? () {
                              widget.onHymnSelected!(hymn);
                              Navigator.of(context).pop();
                            }
                          : null,
                      onPreview: () {
                        ref
                            .read(playerProvider.notifier)
                            .playHymnPreview(hymn);
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  List<Hymn> _filterHymns(List<Hymn> hymns) {
    if (_searchQuery.isEmpty) return hymns;
    final query = _searchQuery.toLowerCase();
    return hymns.where((h) {
      return h.number.toString().contains(query) ||
          h.title.toLowerCase().contains(query) ||
          h.titleAf.toLowerCase().contains(query);
    }).toList();
  }
}

class _HymnListTile extends StatelessWidget {
  final Hymn hymn;
  final VoidCallback? onTap;
  final VoidCallback onPreview;

  const _HymnListTile({
    required this.hymn,
    this.onTap,
    required this.onPreview,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListTile(
      leading: SizedBox(
        width: 48,
        child: Center(
          child: Text(
            '${hymn.number}',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
            ),
          ),
        ),
      ),
      title: Text(hymn.title),
      subtitle: hymn.titleAf.isNotEmpty ? Text(hymn.titleAf) : null,
      trailing: IconButton(
        icon: Icon(
          Icons.play_circle_outline,
          color: theme.colorScheme.primary,
        ),
        onPressed: onPreview,
        tooltip: 'Preview',
      ),
      onTap: onTap,
    );
  }
}
