import 'package:material_ui/material_ui.dart';

import '../models/energy_drink.dart';
import '../models/leaderboard_tier.dart';
import '../services/api_service.dart';

class AssignLeaderboardDialog extends StatefulWidget {
  final DrinkApiService apiService;
  final EnergyDrink drink;

  const AssignLeaderboardDialog({
    super.key,
    required this.apiService,
    required this.drink,
  });

  @override
  State<AssignLeaderboardDialog> createState() =>
      _AssignLeaderboardDialogState();
}

class _AssignLeaderboardDialogState extends State<AssignLeaderboardDialog> {
  List<LeaderboardTier> _tiers = const [];
  LeaderboardTier? _selectedTier;
  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _userErrorMessage;

  @override
  void initState() {
    super.initState();
    _loadTiers();
  }

  Future<void> _loadTiers() async {
    setState(() {
      _isLoading = true;
      _userErrorMessage = null;
    });

    try {
      final tiers = await widget.apiService.fetchLeaderboard();
      if (!mounted) return;
      setState(() {
        _tiers = tiers;
        _selectedTier = tiers.isNotEmpty ? tiers.first : null;
      });
    } catch (e) {
      debugPrint('Failed to load leaderboard tiers: $e');
      if (!mounted) return;
      setState(() {
        _userErrorMessage = 'Nie udało się pobrać listy klasyfikacji.';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _submit() async {
    final drinkId = widget.drink.id;
    final tier = _selectedTier;
    if (_isSubmitting || drinkId == null || tier == null) return;

    setState(() {
      _isSubmitting = true;
      _userErrorMessage = null;
    });

    try {
      await widget.apiService.updateLeaderboardStatus(
        drinkId: drinkId,
        isOnLeaderboard: true,
        tierId: tier.id,
      );
      if (!mounted) return;
      Navigator.of(context).pop(tier);
    } on ApiException catch (e) {
      debugPrint('Failed to assign drink to leaderboard: $e');
      if (!mounted) return;
      setState(() {
        _userErrorMessage = e.statusCode == 401
            ? 'Sesja wygasła. Zaloguj się ponownie.'
            : 'Nie udało się dodać napoju do leaderboarda.';
      });
    } catch (e) {
      debugPrint('Unexpected error assigning drink to leaderboard: $e');
      if (!mounted) return;
      setState(() {
        _userErrorMessage = 'Wystąpił nieoczekiwany błąd zapisu.';
      });
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final flavorPart =
        (widget.drink.flavor != null && widget.drink.flavor!.isNotEmpty)
            ? ' (${widget.drink.flavor})'
            : '';

    return AlertDialog(
      title: const Text('Dodaj do leaderboarda'),
      content: SizedBox(
        width: 400,
        child: _isLoading
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator()),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${widget.drink.brand} — ${widget.drink.name}$flavorPart',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 16),
                  if (_tiers.isEmpty && _userErrorMessage == null)
                    const Text(
                      'Brak zdefiniowanych klasyfikacji w bazie danych.',
                    )
                  else if (_tiers.isNotEmpty)
                    DropdownButtonFormField<LeaderboardTier>(
                      initialValue: _selectedTier,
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
                      onChanged: _isSubmitting
                          ? null
                          : (value) {
                              if (value == null) return;
                              setState(() => _selectedTier = value);
                            },
                    ),
                  if (_userErrorMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _userErrorMessage!,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ],
                ],
              ),
      ),
      actions: [
        TextButton(
          onPressed:
              _isSubmitting ? null : () => Navigator.of(context).pop(null),
          child: const Text('Anuluj'),
        ),
        if (!_isLoading && _tiers.isEmpty && _userErrorMessage != null)
          FilledButton.icon(
            onPressed: _loadTiers,
            icon: const Icon(Icons.refresh),
            label: const Text('Ponów'),
          )
        else
          FilledButton.icon(
            onPressed:
                (_isLoading || _isSubmitting || _selectedTier == null)
                    ? null
                    : _submit,
            icon: _isSubmitting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.leaderboard_outlined),
            label: Text(_isSubmitting ? 'Zapisywanie...' : 'Dodaj'),
          ),
      ],
    );
  }
}