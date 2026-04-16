import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/service.dart';

const _boxName = 'services';
const _uuid = Uuid();

final serviceListProvider =
    StateNotifierProvider<ServiceListNotifier, List<ServiceConfig>>((ref) {
  return ServiceListNotifier();
});

class ServiceListNotifier extends StateNotifier<List<ServiceConfig>> {
  ServiceListNotifier() : super([]) {
    _load();
  }

  Future<void> _load() async {
    final box = await Hive.openBox<String>(_boxName);
    state = box.values
        .map((jsonStr) => ServiceConfig.fromJsonString(jsonStr))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<ServiceConfig> createService(String name) async {
    final service = ServiceConfig(
      id: _uuid.v4(),
      name: name,
    );
    final box = await Hive.openBox<String>(_boxName);
    await box.put(service.id, service.toJsonString());
    state = [service, ...state];
    return service;
  }

  Future<void> updateService(ServiceConfig service) async {
    final box = await Hive.openBox<String>(_boxName);
    await box.put(service.id, service.toJsonString());
    state = [
      for (final s in state)
        if (s.id == service.id) service else s,
    ];
  }

  Future<void> deleteService(String id) async {
    final box = await Hive.openBox<String>(_boxName);
    await box.delete(id);
    state = state.where((s) => s.id != id).toList();
  }
}
