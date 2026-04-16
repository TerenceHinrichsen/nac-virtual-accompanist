import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/hymn.dart';

final hymnCatalogProvider = FutureProvider<List<Hymn>>((ref) async {
  return Hymn.loadAll();
});

final hymnByNumberProvider = Provider.family<Hymn?, int>((ref, number) {
  final catalogAsync = ref.watch(hymnCatalogProvider);
  return catalogAsync.whenOrNull(
    data: (hymns) {
      try {
        return hymns.firstWhere((h) => h.number == number);
      } catch (_) {
        return null;
      }
    },
  );
});
