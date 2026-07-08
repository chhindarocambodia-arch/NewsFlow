int estimateReadingTime(String? text) {
  if (text == null || text.isEmpty) return 0;
  final words = text.trim().split(RegExp(r'\s+')).length;
  return (words / 200).ceil().clamp(1, 99);
}
