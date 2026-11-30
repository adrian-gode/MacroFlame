import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/local_day.dart';
import '../../../core/providers.dart';
import '../../../shared/format.dart';
import '../../diary/presentation/quick_add_dialog.dart';
import '../data/food_remote_source.dart';
import 'amount_sheet.dart';

/// Lebensmittel für eine Mahlzeit suchen und eintragen.
///
/// Ohne Suchbegriff stehen die zuletzt benutzten Lebensmittel oben. Lokale
/// Treffer erscheinen sofort, Open Food Facts wird kurz verzögert gefragt.
/// Nach dem Eintragen bleibt die Seite offen, damit man mehrere Dinge
/// hintereinander eintragen kann.
class AddFoodPage extends ConsumerStatefulWidget {
  const AddFoodPage({super.key, required this.day, required this.slot});

  final LocalDay day;
  final int slot;

  @override
  ConsumerState<AddFoodPage> createState() => _AddFoodPageState();
}

class _AddFoodPageState extends ConsumerState<AddFoodPage> {
  static const _debounce = Duration(milliseconds: 400);

  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();
  Timer? _debounceTimer;

  String _query = '';
  List<Food> _localResults = const [];
  List<RemoteSearchHit>? _remoteResults;
  bool _remoteLoading = false;
  String? _remoteError;
  int _requestId = 0;

  /// Barcode des Treffers, dessen Nährwerte gerade geladen werden.
  String? _loadingBarcode;

  /// Ein gescanntes Produkt wird gerade bei Open Food Facts nachgeschlagen.
  bool _scanLoading = false;

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _onQueryChanged(String value) async {
    final query = value.trim();
    _debounceTimer?.cancel();
    final requestId = ++_requestId;
    setState(() {
      _query = query;
      _remoteResults = null;
      _remoteError = null;
      _remoteLoading = query.length >= 2;
    });
    if (query.isEmpty) return;

    final repo = ref.read(foodRepositoryProvider);
    final local = await repo.searchLocal(query);
    if (!mounted || requestId != _requestId) return;
    setState(() => _localResults = local);

    if (query.length < 2) return;
    _debounceTimer = Timer(_debounce, () => _searchRemote(query, requestId));
  }

  Future<void> _searchRemote(String query, int requestId) async {
    try {
      final results = await ref
          .read(foodRepositoryProvider)
          .searchRemote(query);
      if (!mounted || requestId != _requestId) return;
      // Schon lokal gespeicherte Produkte nicht doppelt anzeigen.
      final known = _localResults.map((f) => f.barcode).nonNulls.toSet();
      setState(() {
        _remoteResults = results
            .where((r) => !known.contains(r.barcode))
            .toList();
        _remoteLoading = false;
      });
    } on RemoteFoodException catch (e) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _remoteError = e.message;
        _remoteLoading = false;
      });
    }
  }

  Future<void> _pickFood(Food food) async {
    final result = await showAmountSheet(context, food);
    if (result == null) return;
    await _add(food, result.grams, result.unit, result.unitCount);
  }

  /// Lädt die Nährwerte des Treffers, speichert ihn lokal und fragt die Menge.
  Future<void> _pickRemote(RemoteSearchHit hit) async {
    if (_loadingBarcode != null) return;
    setState(() => _loadingBarcode = hit.barcode);
    final repo = ref.read(foodRepositoryProvider);
    try {
      final remote = await repo.findRemoteByBarcode(hit.barcode);
      if (!mounted) return;
      if (remote == null) {
        _showMessage(
          'Für „${hit.name}“ fehlen bei Open Food Facts die Nährwerte. '
          'Nutze den Schnelleintrag.',
        );
        return;
      }
      final food = await repo.saveRemote(remote);
      if (!mounted) return;
      setState(() => _loadingBarcode = null);
      await _pickFood(food);
    } on RemoteFoodException catch (e) {
      if (mounted) _showMessage(e.message);
    } finally {
      if (mounted && _loadingBarcode != null) {
        setState(() => _loadingBarcode = null);
      }
    }
  }

  /// Barcode scannen: erst lokal nachsehen (geht offline und sofort), sonst
  /// bei Open Food Facts. Danach direkt der Mengen-Dialog.
  Future<void> _scan() async {
    FocusScope.of(context).unfocus();
    final barcode = await ref.read(barcodeScannerProvider)(context);
    if (barcode == null || !mounted) return;

    final repo = ref.read(foodRepositoryProvider);
    final local = await repo.findByBarcode(barcode);
    if (!mounted) return;
    if (local != null) return _pickFood(local);

    setState(() => _scanLoading = true);
    try {
      final remote = await repo.findRemoteByBarcode(barcode);
      if (!mounted) return;
      if (remote == null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                'Produkt $barcode nicht gefunden oder ohne Nährwerte.',
              ),
              action: SnackBarAction(
                label: 'Schnelleintrag',
                onPressed: _quickAdd,
              ),
            ),
          );
        return;
      }
      final food = await repo.saveRemote(remote);
      if (!mounted) return;
      setState(() => _scanLoading = false);
      await _pickFood(food);
    } on RemoteFoodException catch (e) {
      if (mounted) _showMessage(e.message);
    } finally {
      if (mounted && _scanLoading) setState(() => _scanLoading = false);
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  /// Ein Tap: gleiche Menge und Einheit wie beim letzten Mal.
  Future<void> _addLikeLastTime(Food food) async {
    final units = await ref.read(foodRepositoryProvider).unitsFor(food.id);
    final unit = units.where((u) => u.id == food.lastUnitId).firstOrNull;
    await _add(food, food.lastGrams!, unit, food.lastUnitCount);
  }

  Future<void> _add(
    Food food,
    double grams,
    FoodUnit? unit,
    double? count,
  ) async {
    await ref
        .read(diaryRepositoryProvider)
        .addFood(
          day: widget.day,
          slot: widget.slot,
          food: food,
          grams: grams,
          unit: unit,
          unitCount: count,
        );
    if (!mounted) return;
    _showAdded(food.name);
    if (_query.isNotEmpty) {
      _searchController.clear();
      _onQueryChanged('');
    }
  }

  Future<void> _quickAdd() async {
    final result = await showQuickAddDialog(context);
    if (result == null) return;
    await ref
        .read(diaryRepositoryProvider)
        .addQuick(
          day: widget.day,
          slot: widget.slot,
          name: result.name,
          nutrition: result.nutrition,
        );
    if (mounted) _showAdded(result.name);
  }

  void _showAdded(String name) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('„$name“ hinzugefügt'),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _searchController,
          focusNode: _searchFocus,
          autofocus: true,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Mahlzeit ${widget.slot + 1}: Lebensmittel suchen',
            border: InputBorder.none,
          ),
          onChanged: _onQueryChanged,
        ),
        actions: [
          if (_query.isNotEmpty)
            IconButton(
              tooltip: 'Suche leeren',
              icon: const Icon(Icons.clear),
              onPressed: () {
                _searchController.clear();
                _onQueryChanged('');
                _searchFocus.requestFocus();
              },
            ),
          IconButton(
            tooltip: 'Barcode scannen',
            icon: const Icon(Icons.qr_code_scanner),
            onPressed: _scanLoading ? null : _scan,
          ),
          IconButton(
            tooltip: 'Schnelleintrag',
            icon: const Icon(Icons.bolt),
            onPressed: _quickAdd,
          ),
        ],
        bottom: _scanLoading
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4),
                child: LinearProgressIndicator(),
              )
            : null,
      ),
      body: _query.isEmpty ? _buildRecent() : _buildResults(),
    );
  }

  Widget _buildRecent() {
    final recent = ref.watch(recentFoodsProvider);
    return recent.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(child: Text('Fehler: $error')),
      data: (foods) {
        if (foods.isEmpty) {
          return const _Hint(
            'Suche nach einem Lebensmittel. Was du einmal eingetragen hast, '
            'erscheint hier für den schnellen Zugriff.',
          );
        }
        return ListView(
          children: [
            const _SectionHeader('Zuletzt verwendet'),
            for (final food in foods) _localTile(food),
          ],
        );
      },
    );
  }

  Widget _buildResults() {
    final remote = _remoteResults;
    return ListView(
      children: [
        if (_localResults.isNotEmpty) ...[
          const _SectionHeader('Gespeichert'),
          for (final food in _localResults) _localTile(food),
        ],
        const _SectionHeader('Open Food Facts'),
        if (_remoteLoading)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_remoteError != null)
          _Hint(_remoteError!)
        else if (_query.length < 2)
          const _Hint('Mindestens 2 Zeichen für die Online-Suche.')
        else if (remote != null && remote.isEmpty)
          const _Hint('Keine Treffer.')
        else if (remote != null)
          for (final r in remote)
            ListTile(
              title: Text(r.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: r.brand == null ? null : Text(r.brand!),
              trailing: _loadingBarcode == r.barcode
                  ? const SizedBox.square(
                      dimension: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : null,
              onTap: () => _pickRemote(r),
            ),
      ],
    );
  }

  Widget _localTile(Food food) {
    return ListTile(
      title: Text(food.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        _subtitle(food.brand, food.kcalPer100, food.isLiquid ? 'ml' : 'g'),
      ),
      trailing: food.lastGrams == null
          ? null
          : IconButton(
              tooltip: 'Wie zuletzt eintragen',
              icon: const Icon(Icons.add_circle_outline),
              onPressed: () => _addLikeLastTime(food),
            ),
      onTap: () => _pickFood(food),
    );
  }

  static String _subtitle(String? brand, double kcalPer100, String unit) {
    final kcal = '${formatWhole(kcalPer100)} kcal / 100 $unit';
    return brand == null || brand.isEmpty ? kcal : '$brand · $kcal';
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        text,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    );
  }
}
