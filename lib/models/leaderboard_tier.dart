import 'energy_drink.dart';

class LeaderboardTier {
  final int id;
  final String name;
  final int sortOrder;
  final String? colorHex;
  final List<EnergyDrink> drinks;

  const LeaderboardTier({
    required this.id,
    required this.name,
    required this.sortOrder,
    this.colorHex,
    this.drinks = const [],
  });

  factory LeaderboardTier.fromJson(Map<String, dynamic> json) {
    final rawDrinks = json['drinks'] as List<dynamic>? ?? const [];

    return LeaderboardTier(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String? ?? '',
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      colorHex: json['color_hex'] as String?,
      drinks: rawDrinks
          .map((item) => EnergyDrink.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LeaderboardTier &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
