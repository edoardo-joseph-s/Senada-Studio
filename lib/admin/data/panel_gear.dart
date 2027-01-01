import '../../data/sample_details.dart';

enum GearCondition {
  good('Baik'),
  service('Perlu servis'),
  broken('Nggak bisa dipakai');

  const GearCondition(this.label);

  final String label;
}

/// Satu jenis alat di sebuah room.
class Gear {
  Gear(
    this.name,
    this.brand,
    this.count,
    this.group, {
    this.condition = GearCondition.good,
  });

  String name;
  String brand;
  int count;
  String group;
  GearCondition condition;

  /// Ditampilkan di halaman Alat di Ruangan.
  bool shown = true;
}

final gearGroups = SampleDetails.equipment.keys.toList();

/// Alat yang sama dengan halaman Alat di Ruangan di aplikasi.
List<Gear> sampleGear({bool ampInService = false}) => [
  for (final MapEntry(key: group, value: items)
      in SampleDetails.equipment.entries)
    for (final (icon, name, brand, count) in items)
      if (int.tryParse(count.split(' ').first) case final number?)
        Gear(
          name,
          brand,
          number,
          group,
          condition: ampInService && icon == 'amp'
              ? GearCondition.service
              : GearCondition.good,
        ),
];
