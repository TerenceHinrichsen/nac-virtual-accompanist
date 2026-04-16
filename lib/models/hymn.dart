import 'dart:convert';
import 'package:flutter/services.dart';

class Hymn {
  final int number;
  final String title;
  final String titleAf;
  final bool hasIntro;
  final bool hasPostlude;
  final int maxVerses;

  const Hymn({
    required this.number,
    required this.title,
    required this.titleAf,
    required this.hasIntro,
    required this.hasPostlude,
    required this.maxVerses,
  });

  factory Hymn.fromJson(Map<String, dynamic> json) {
    return Hymn(
      number: json['number'] as int,
      title: json['title'] as String,
      titleAf: json['titleAf'] as String? ?? '',
      hasIntro: json['hasIntro'] as bool? ?? true,
      hasPostlude: json['hasPostlude'] as bool? ?? true,
      maxVerses: json['maxVerses'] as int? ?? 4,
    );
  }

  String get paddedNumber => number.toString().padLeft(3, '0');

  String introAssetPath() => 'assets/audio/hymn_${paddedNumber}_intro.mp3';
  String verseAssetPath() => 'assets/audio/hymn_${paddedNumber}_verse.mp3';
  String postludeAssetPath() => 'assets/audio/hymn_${paddedNumber}_postlude.mp3';

  static Future<List<Hymn>> loadAll() async {
    final jsonString = await rootBundle.loadString('assets/data/hymns.json');
    final List<dynamic> jsonList = json.decode(jsonString);
    return jsonList.map((j) => Hymn.fromJson(j as Map<String, dynamic>)).toList();
  }

  @override
  String toString() => 'Hymn $number: $title';
}
