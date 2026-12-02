class EnergyDrink {
  final int? id;
  final String name;
  final String brand;
  final String? flavor;
  final int caffeineMg;
  final int volume;
  final bool isOnLeaderboard;
  final int? leaderboardTierId;
  final int? leaderboardOrder;
  final String? createdAt;

  const EnergyDrink({
    this.id,
    required this.name,
    required this.brand,
    this.flavor,
    required this.caffeineMg,
    required this.volume,
    this.isOnLeaderboard = false,
    this.leaderboardTierId,
    this.leaderboardOrder,
    this.createdAt,
  });

  factory EnergyDrink.fromJson(Map<String, dynamic> json) {
    final rawFlag = json['is_on_leaderboard'] ?? json['isOnLeaderboard'];

    return EnergyDrink(
      id: (json['id'] as num?)?.toInt(),
      name: json['name'] as String? ?? '',
      brand: json['brand'] as String? ?? '',
      flavor: json['flavor'] as String?,
      caffeineMg: (json['caffeine_mg'] as num?)?.toInt() ?? 80,
      volume: (json['volume'] as num?)?.toInt() ?? 250,
      isOnLeaderboard: rawFlag == true || rawFlag == 1,
      leaderboardTierId: (json['leaderboard_tier_id'] as num?)?.toInt(),
      leaderboardOrder: (json['leaderboard_order'] as num?)?.toInt(),
      createdAt: json['created_at'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'brand': brand,
      'flavor': flavor,
      'caffeine_mg': caffeineMg,
      'volume': volume,
      'is_on_leaderboard': isOnLeaderboard,
      'leaderboard_tier_id': leaderboardTierId,
    };
  }
}
