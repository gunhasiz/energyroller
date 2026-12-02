import 'package:material_ui/material_ui.dart';

import '../models/energy_drink.dart';
import '../models/leaderboard_tier.dart';
import '../services/api_service.dart';

class LeaderboardScreen extends StatefulWidget {
  final DrinkApiService apiService;

  const LeaderboardScreen({super.key, required this.apiService});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  List<LeaderboardTier> _tiers = const [];
  List<EnergyDrink> _availableDrinks = const [];
  bool _isLoading = true;
  bool _isMutating = false;
  String? _userErrorMessage;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _userErrorMessage = null;
    });

    try {
      final results = await Future.wait([
        widget.apiService.fetchLeaderboard(),
        widget.apiService.fetchAll(),
      ]);

      if (!mounted) return;

      final tiers = results[0] as List<LeaderboardTier>;
      final allDrinks = results[1] as List<EnergyDrink>;

      setState(() {
        _tiers = tiers;
        _availableDrinks = allDrinks.where((d) => !d.isOnLeaderboard).toList();
      });
    } catch (e) {
      debugPrint('Failed to load leaderboard data: $e');

      if (!mounted) return;

      setState(() {
        _userErrorMessage = 'Nie udało się pobrać tabeli leaderboard.';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _openAssignDialog({LeaderboardTier? initialTier}) async {
    if (_tiers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Brak klasyfikacji w tabeli leaderboard_tiers w bazie danych.',
          ),
        ),
      );
      return;
    }

    if (_availableDrinks.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Wszystkie energetyki z bazy znajdują się już na leaderboardzie.',
          ),
        ),
      );
      return;
    }

    EnergyDrink selectedDrink = _availableDrinks.first;
    LeaderboardTier selectedTier = initialTier ?? _tiers.first;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Dodaj do leaderboarda'),
              content: SizedBox(
                width: 420,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<EnergyDrink>(
                      initialValue: selectedDrink,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Energetyk',
                        border: OutlineInputBorder(),
                      ),
                      items: _availableDrinks.map((drink) {
                        final flavorPart =
                            (drink.flavor != null && drink.flavor!.isNotEmpty)
                            ? ' (${drink.flavor})'
                            : '';
                        return DropdownMenuItem(
                          value: drink,
                          child: Text(
                            '${drink.brand} — ${drink.name}$flavorPart',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        setDialogState(() => selectedDrink = value);
                      },
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<LeaderboardTier>(
                      initialValue: selectedTier,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Klasyfikacja',
                        border: OutlineInputBorder(),
                      ),
                      items: _tiers
                          .map(
                            (tier) => DropdownMenuItem(
                              value: tier,
                              child: Text(tier.name),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        setDialogState(() => selectedTier = value);
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Anuluj'),
                ),
                FilledButton.icon(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  icon: const Icon(Icons.check),
                  label: const Text('Dodaj'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed == true && selectedDrink.id != null) {
      await _updateDrinkLeaderboard(
        drinkId: selectedDrink.id!,
        isOnLeaderboard: true,
        tierId: selectedTier.id,
      );
    }
  }

  Future<void> _updateDrinkLeaderboard({
    required int drinkId,
    required bool isOnLeaderboard,
    int? tierId,
  }) async {
    setState(() => _isMutating = true);

    try {
      await widget.apiService.updateLeaderboardStatus(
        drinkId: drinkId,
        isOnLeaderboard: isOnLeaderboard,
        tierId: tierId,
      );

      await _loadData();
    } on ApiException catch (e) {
      debugPrint('Failed to update leaderboard status: $e');

      if (!mounted) return;

      final message = e.statusCode == 401
          ? 'Sesja wygasła. Zaloguj się ponownie.'
          : 'Nie udało się zaktualizować leaderboarda.';

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } catch (e) {
      debugPrint('Unexpected error updating leaderboard: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Wystąpił nieoczekiwany błąd.')),
      );
    } finally {
      if (mounted) {
        setState(() => _isMutating = false);
      }
    }
  }

  Color _resolveTierColor(String? colorHex, ThemeData theme) {
    if (colorHex != null && colorHex.trim().isNotEmpty) {
      final normalized = colorHex.trim().replaceFirst('#', '');
      if (normalized.length == 6 || normalized.length == 8) {
        final fullHex = normalized.length == 6 ? 'FF$normalized' : normalized;
        final parsed = int.tryParse(fullHex, radix: 16);

        if (parsed != null) {
          return Color(parsed);
        }
      }
    }
    return theme.colorScheme.secondaryContainer;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isAuthenticated = widget.apiService.isAuthenticated;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Leaderboard'),
        actions: [
          if (isAuthenticated)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: FilledButton.tonalIcon(
                onPressed: (_isLoading || _isMutating || _tiers.isEmpty)
                    ? null
                    : () => _openAssignDialog(),
                icon: const Icon(Icons.add),
                label: const Text('Dodaj do rankingu'),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _userErrorMessage != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _userErrorMessage!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _loadData,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Spróbuj ponownie'),
                  ),
                ],
              ),
            )
          : _tiers.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Brak zdefiniowanych klasyfikacji w bazie danych.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1080),
                  child: Table(
                    border: TableBorder.all(
                      color: theme.colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    columnWidths: const {
                      0: IntrinsicColumnWidth(),
                      1: FlexColumnWidth(),
                    },
                    defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                    children: [
                      TableRow(
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest,
                        ),
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 14,
                            ),
                            child: Text(
                              'Klasyfikacja',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 14,
                            ),
                            child: Text(
                              'Energetyki',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      for (final tier in _tiers)
                        _buildTierRow(
                          context,
                          tier: tier,
                          isAuthenticated: isAuthenticated,
                        ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  TableRow _buildTierRow(
    BuildContext context, {
    required LeaderboardTier tier,
    required bool isAuthenticated,
  }) {
    final theme = Theme.of(context);
    final badgeColor = _resolveTierColor(tier.colorHex, theme);

    return TableRow(
      children: [
        Container(
          constraints: const BoxConstraints(minWidth: 160, minHeight: 72),
          color: badgeColor.withValues(alpha: 0.22),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          alignment: Alignment.center,
          child: Text(
            tier.name,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: tier.drinks.isEmpty
                    ? Text(
                        'Brak wpisów',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      )
                    : Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: tier.drinks.map((drink) {
                          final flavorPart =
                              (drink.flavor != null && drink.flavor!.isNotEmpty)
                              ? ' • ${drink.flavor}'
                              : '';
                          final label =
                              '${drink.brand} ${drink.name}$flavorPart';

                          if (!isAuthenticated || drink.id == null) {
                            return Chip(label: Text(label));
                          }

                          return InputChip(
                            label: Text(label),
                            onDeleted: _isMutating
                                ? null
                                : () => _updateDrinkLeaderboard(
                                    drinkId: drink.id!,
                                    isOnLeaderboard: false,
                                  ),
                            deleteButtonTooltipMessage:
                                'Usuń z leaderboarda (przywróć do losowania)',
                          );
                        }).toList(),
                      ),
              ),
              if (isAuthenticated) ...[
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Dodaj do klasyfikacji ${tier.name}',
                  onPressed: _isMutating
                      ? null
                      : () => _openAssignDialog(initialTier: tier),
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
