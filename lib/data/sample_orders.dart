import '../models/order.dart';
import '../models/review.dart';
import 'sample_studios.dart';

/// Pesanan contoh dari design. Dibuat baru tiap kali karena isinya bisa berubah.
List<Order> sampleOrders() => [
  Order(
    code: 'SND-3012-112',
    studio: SampleStudios.kemang,
    room: 'Room 3',
    start: DateTime(2026, 12, 30, 19),
    status: OrderStatus.active,
    paidAt: DateTime(2026, 12, 25, 10, 12),
  ),
  Order(
    code: 'SND-2812-044',
    studio: SampleStudios.irama,
    room: 'Room 1',
    start: DateTime(2026, 12, 28, 19),
    status: OrderStatus.cancelled,
    paidAt: DateTime(2026, 12, 24, 19, 5),
    refund: Refund(RefundReason.studio, 295600),
  ),
  Order(
    code: 'SND-2012-041',
    studio: SampleStudios.akustika.withRoom('VIP Room', 225000),
    room: 'Room 3',
    start: DateTime(2026, 12, 20, 19),
    status: OrderStatus.done,
    paidAt: DateTime(2026, 12, 18, 13, 20),
  ),
  Order(
    code: 'SND-1412-019',
    studio: SampleStudios.bintaro.withRoom('Deluxe Room', 150000),
    room: 'Room 1',
    start: DateTime(2026, 12, 14, 15),
    status: OrderStatus.done,
    paidAt: DateTime(2026, 12, 12, 10, 5),
    review: const Review(
      author: 'Raka Pratama',
      when: '1 minggu lalu',
      stars: 5,
      room: 'Room 1',
      text:
          'Ruangannya luas dan alatnya terawat. Bakal balik lagi buat latihan.',
    ),
  ),
  Order(
    code: 'SND-1012-008',
    studio: SampleStudios.kemang.withRoom('Regular Room', 120000),
    room: 'Room 2',
    start: DateTime(2026, 12, 10, 13),
    status: OrderStatus.expired,
  ),
  Order(
    code: 'SND-0612-022',
    studio: SampleStudios.kemang.withRoom('Regular Room', 120000),
    room: 'Room 2',
    start: DateTime(2026, 12, 6, 13),
    status: OrderStatus.noShow,
  ),
  Order(
    code: 'SND-2811-063',
    studio: SampleStudios.bintaro.withRoom('Deluxe Room', 150000),
    room: 'Room 1',
    start: DateTime(2026, 11, 28, 15),
    status: OrderStatus.cancelled,
    paidAt: DateTime(2026, 11, 25, 19, 30),
    refund: Refund(
      RefundReason.customer,
      333000,
      account: const RefundAccount(
        bank: 'BCA',
        number: '1234567890',
        owner: 'Raka Pratama',
      ),
      sentAt: DateTime(2026, 12, 3),
    ),
  ),
];
