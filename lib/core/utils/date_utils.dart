import 'package:cloud_firestore/cloud_firestore.dart';

DateTime parseTimestamp(dynamic value, {DateTime Function()? orElse}) {
  if (value == null) return (orElse ?? DateTime.now)();
  if (value is String) return DateTime.parse(value);
  if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
  if (value is Timestamp) return value.toDate();
  return (orElse ?? DateTime.now)();
}

DateTime? tryParseTimestamp(dynamic value) {
  if (value == null) return null;
  if (value is String) return DateTime.tryParse(value);
  if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
  if (value is Timestamp) return value.toDate();
  return null;
}
