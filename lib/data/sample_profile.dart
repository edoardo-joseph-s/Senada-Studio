import '../models/dates.dart';
import '../models/review.dart';
import '../models/studio.dart';
import 'sample_studios.dart';

typedef ViewedStudio = ({Studio studio, DateTime at});

/// Tiga studio hari ini dan tiga kemarin, sesuai design.
List<ViewedStudio> sampleViewed(DateTime now) => [
  for (final studio in [
    SampleStudios.akustika,
    SampleStudios.gema,
    SampleStudios.nadaKita,
  ])
    (studio: studio, at: now),
  for (final studio in [
    SampleStudios.irama,
    SampleStudios.ruangNada,
    SampleStudios.melodi,
  ])
    (studio: studio, at: now.addDays(-1)),
];

/// [hiddenReason] terisi kalau ulasannya disembunyikan tim Senada.
typedef PastReview = ({
  Studio studio,
  DateTime date,
  Review review,
  String? hiddenReason,
});

final List<PastReview> samplePastReviews = [
  (
    studio: SampleStudios.gema,
    date: DateTime(2026, 11, 22),
    review: const Review(
      author: 'Nama Pengguna',
      when: '1 bulan lalu',
      stars: 4,
      room: 'Room 1',
      text: 'Suaranya oke, cuma parkirannya agak sempit.',
    ),
    hiddenReason: null,
  ),
  (
    studio: SampleStudios.melodi,
    date: DateTime(2026, 11, 8),
    review: const Review(
      author: 'Nama Pengguna',
      when: '1 bulan lalu',
      stars: 5,
      room: 'Room 1',
      text: 'Mau patungan sewa? Hubungi aku di 08xx-xxxx-xxxx.',
    ),
    hiddenReason: 'Berisi nomor pribadi. Cuma kamu yang bisa lihat ulasan ini.',
  ),
];
