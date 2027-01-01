class Review {
  const Review({
    required this.author,
    required this.when,
    required this.stars,
    required this.room,
    required this.text,
    this.photos = const [],
    this.reply,
  });

  final String author;
  final String when;
  final int stars;
  final String room;
  final String text;
  final List<String> photos;
  final String? reply;
}

/// Jumlah ulasan per bintang, dari 5 ke 1, dihitung dari rata-ratanya.
/// shortcut: perkiraan untuk data contoh, ganti dengan hitungan dari server.
List<int> ratingSpread(double rating, int count) {
  final three = (count * 0.025).round();
  final four = (count * (5 - rating)).round() - 2 * three;
  return [count - four - three, four, three, 0, 0];
}
