enum GearCondition {
  good('Baik', 'baik'),
  service('Perlu servis', 'servis'),
  broken('Nggak bisa dipakai', 'rusak');

  const GearCondition(this.label, this.key);

  final String label;

  /// Namanya di server.
  final String key;
}

/// Satu jenis alat di sebuah room.
class Gear {
  const Gear(
    this.name,
    this.brand,
    this.count,
    this.group, {
    this.condition = GearCondition.good,
  });

  Gear.fromJson(Map<String, dynamic> json)
    : name = json['nama'],
      brand = json['merek'],
      count = json['jumlah'],
      group = json['kategori'],
      condition = GearCondition.values.firstWhere(
        (c) => c.key == json['kondisi'],
      );

  final String name;
  final String brand;
  final int count;
  final String group;
  final GearCondition condition;

  Map<String, Object> get json => {
    'nama': name,
    'merek': brand,
    'jumlah': count,
    'kategori': group,
    'kondisi': condition.key,
  };
}

const gearGroups = ['Instrumen', 'Audio & Amplifier', 'Vokal & Aksesoris'];
