import 'dart:convert';

class ServiceHymn {
  final int hymnNumber;
  bool playIntro;
  int verseCount;
  bool playPostlude;

  ServiceHymn({
    required this.hymnNumber,
    this.playIntro = true,
    this.verseCount = 1,
    this.playPostlude = true,
  });

  Map<String, dynamic> toJson() => {
        'hymnNumber': hymnNumber,
        'playIntro': playIntro,
        'verseCount': verseCount,
        'playPostlude': playPostlude,
      };

  factory ServiceHymn.fromJson(Map<String, dynamic> json) {
    return ServiceHymn(
      hymnNumber: json['hymnNumber'] as int,
      playIntro: json['playIntro'] as bool? ?? true,
      verseCount: json['verseCount'] as int? ?? 1,
      playPostlude: json['playPostlude'] as bool? ?? true,
    );
  }
}

class ServiceConfig {
  final String id;
  String name;
  final DateTime createdAt;
  final List<ServiceHymn> hymns;

  ServiceConfig({
    required this.id,
    required this.name,
    DateTime? createdAt,
    List<ServiceHymn>? hymns,
  })  : createdAt = createdAt ?? DateTime.now(),
        hymns = hymns ?? [];

  String toJsonString() => json.encode({
        'id': id,
        'name': name,
        'createdAt': createdAt.toIso8601String(),
        'hymns': hymns.map((h) => h.toJson()).toList(),
      });

  factory ServiceConfig.fromJsonString(String jsonString) {
    final map = json.decode(jsonString) as Map<String, dynamic>;
    return ServiceConfig(
      id: map['id'] as String,
      name: map['name'] as String,
      createdAt: DateTime.parse(map['createdAt'] as String),
      hymns: (map['hymns'] as List)
          .map((h) => ServiceHymn.fromJson(h as Map<String, dynamic>))
          .toList(),
    );
  }
}
