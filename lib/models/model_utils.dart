import 'package:cloud_firestore/cloud_firestore.dart';

/// Small helpers used by every model to read Firestore data safely.
DateTime? toDate(dynamic v) {
  if (v is Timestamp) return v.toDate();
  if (v is DateTime) return v;
  if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
  if (v is String) return DateTime.tryParse(v);
  return null;
}

Timestamp? toTs(DateTime? d) => d == null ? null : Timestamp.fromDate(d);

List<String> strList(dynamic v) =>
    v is List ? v.map((e) => e.toString()).toList() : <String>[];

double toDouble(dynamic v, [double fallback = 0]) =>
    v is num ? v.toDouble() : fallback;

int toInt(dynamic v, [int fallback = 0]) => v is num ? v.toInt() : fallback;

Map<String, double> doubleMap(dynamic v) {
  if (v is Map) {
    return v.map((k, val) => MapEntry(k.toString(), toDouble(val)));
  }
  return <String, double>{};
}

/// Date-only value in UTC, so day differences are never affected by daylight saving.
DateTime dateOnlyUtc(DateTime d) => DateTime.utc(d.year, d.month, d.day);
