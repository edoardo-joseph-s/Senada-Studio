import 'studio.dart';

enum StudioSort {
  nearest('Terdekat'),
  rating('Rating Tertinggi'),
  cheapest('Termurah');

  const StudioSort(this.label);

  final String label;

  List<Studio> apply(Iterable<Studio> studios) => [...studios]
    ..sort(
      (a, b) => switch (this) {
        nearest => a.distanceKm.compareTo(b.distanceKm),
        rating => b.rating.compareTo(a.rating),
        cheapest => a.pricePerHour.compareTo(b.pricePerHour),
      },
    );
}

enum PriceRange {
  low('< Rp100 rb', 0, 99999),
  mid('Rp100–150 rb', 100000, 150000),
  high('> Rp150 rb', 150001, 1 << 40);

  const PriceRange(this.label, this.min, this.max);

  final String label;
  final int min;
  final int max;
}

enum CapacityRange {
  small('1–4 orang', 1, 4),
  medium('5–8 orang', 5, 8),
  large('9+ orang', 9, 1 << 20);

  const CapacityRange(this.label, this.min, this.max);

  final String label;
  final int min;
  final int max;
}

const allCategories = 'Semua';
const studioCategories = [
  allCategories,
  'Rehearsal',
  'Recording',
  'Podcast',
  'Mixing',
];
const studioFacilities = ['AC', 'Wi-Fi', 'Parkir', 'Operator'];

class SearchFilter {
  const SearchFilter({
    this.sort = StudioSort.nearest,
    this.category = allCategories,
    this.price,
    this.capacity,
    this.facilities = const {},
  });

  final StudioSort sort;
  final String category;
  final PriceRange? price;
  final CapacityRange? capacity;
  final Set<String> facilities;

  /// [price] dan [capacity] dibungkus fungsi supaya bisa dikosongkan.
  SearchFilter copyWith({
    StudioSort? sort,
    String? category,
    PriceRange? Function()? price,
    CapacityRange? Function()? capacity,
    Set<String>? facilities,
  }) => SearchFilter(
    sort: sort ?? this.sort,
    category: category ?? this.category,
    price: price == null ? this.price : price(),
    capacity: capacity == null ? this.capacity : capacity(),
    facilities: facilities ?? this.facilities,
  );

  List<Studio> apply(Iterable<Studio> studios, String query) {
    final text = query.trim().toLowerCase();
    final price = this.price;
    final capacity = this.capacity;
    return sort.apply(
      studios.where(
        (s) =>
            '${s.title} ${s.name} ${s.area} ${s.city}'.toLowerCase().contains(
              text,
            ) &&
            (category == allCategories || s.categories.contains(category)) &&
            (price == null ||
                s.pricePerHour >= price.min && s.pricePerHour <= price.max) &&
            (capacity == null ||
                s.capacity >= capacity.min &&
                    (s.minCapacity ?? s.capacity) <= capacity.max) &&
            s.facilities.containsAll(facilities),
      ),
    );
  }
}
