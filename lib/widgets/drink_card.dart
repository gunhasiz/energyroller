import 'package:material_ui/material_ui.dart';

import '../models/energy_drink.dart';

class DrinkCard extends StatelessWidget {
  final EnergyDrink drink;
  final VoidCallback? onAddToLeaderboard;
  final String? assignedTierName;

  const DrinkCard({
    super.key,
    required this.drink,
    this.onAddToLeaderboard,
    this.assignedTierName,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasFlavor = drink.flavor != null && drink.flavor!.trim().isNotEmpty;

    return SizedBox(
      width: 280,
      child: Card(
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                drink.brand.toUpperCase(),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                drink.name,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                hasFlavor ? drink.flavor! : 'Klasyczny',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Chip(
                    avatar: const Icon(Icons.bolt, size: 16),
                    label: Text('${drink.caffeineMg} mg'),
                  ),
                  Chip(
                    avatar: const Icon(Icons.local_drink_outlined, size: 16),
                    label: Text('${drink.volume} ml'),
                  ),
                ],
              ),
              if (drink.isOnLeaderboard) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: Chip(
                    avatar: Icon(
                      Icons.check_circle_outline,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                    label: Text(
                      assignedTierName != null
                          ? 'Leaderboard: $assignedTierName'
                          : 'Na leaderboardzie',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ] else if (onAddToLeaderboard != null) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: onAddToLeaderboard,
                    icon: const Icon(Icons.leaderboard_outlined, size: 18),
                    label: const Text('Dodaj do leaderboarda'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}