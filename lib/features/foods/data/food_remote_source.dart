// Die neuere Nährwert-API (v3.5, `Product.nutrition`) liefert bisher nur eine
// untypisierte Map. Wir nutzen bewusst die stabile, typisierte API v3 mit
// `nutriments`, bis das Paket dafür Klassen anbietet.
// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:openfoodfacts/openfoodfacts.dart';

/// Ein Suchtreffer: nur Name und Marke. Die Nährwerte werden erst geladen,
/// wenn der Nutzer den Treffer antippt ([FoodRemoteSource.findByBarcode]).
class RemoteSearchHit {
  const RemoteSearchHit({
    required this.barcode,
    required this.name,
    this.brand,
  });

  final String barcode;
  final String name;
  final String? brand;
}

/// Ein Produkt mit Nährwerten, noch nicht lokal gespeichert.
class RemoteFood {
  const RemoteFood({
    required this.barcode,
    required this.name,
    this.brand,
    required this.kcalPer100,
    required this.proteinPer100,
    required this.carbsPer100,
    required this.fatPer100,
    this.isLiquid = false,
    this.servingGrams,
    this.servingLabel,
  });

  final String barcode;
  final String name;
  final String? brand;
  final double kcalPer100;
  final double proteinPer100;
  final double carbsPer100;
  final double fatPer100;
  final bool isLiquid;

  /// Portionsgröße laut Hersteller, falls bekannt (z. B. 40 für „1 Riegel“).
  final double? servingGrams;
  final String? servingLabel;
}

enum RemoteErrorKind {
  /// Kein Netz (keine Verbindung zum Server möglich).
  offline,

  /// Server antwortet nicht oder mit Fehler (z. B. überlastet).
  unavailable,
}

class RemoteFoodException implements Exception {
  const RemoteFoodException(this.kind, [this.detail]);

  final RemoteErrorKind kind;
  final Object? detail;

  String get message => switch (kind) {
    RemoteErrorKind.offline => 'Keine Internetverbindung. Gespeicherte Lebensmittel findest du trotzdem.',
    RemoteErrorKind.unavailable =>
      'Open Food Facts ist gerade nicht erreichbar. Versuch es gleich nochmal.',
  };

  @override
  String toString() => 'RemoteFoodException($kind, $detail)';
}

/// Schnittstelle zur Online-Datenbank. In Tests durch eine Attrappe ersetzbar.
/// Fehler kommen als [RemoteFoodException].
abstract interface class FoodRemoteSource {
  Future<List<RemoteSearchHit>> search(String query);

  /// `null`, wenn es das Produkt nicht gibt oder Nährwerte fehlen.
  Future<RemoteFood?> findByBarcode(String barcode);
}

/// Anbindung an Open Food Facts.
///
/// Suche über search.openfoodfacts.org: schnell und tolerant gegenüber
/// Tippfehlern. Die alte Suche (`/cgi/search.pl`) ist stark überlastet und
/// lieferte oft Fehler. Nährwerte kommen aus der Produkt-API per Barcode.
class OpenFoodFactsSource implements FoodRemoteSource {
  OpenFoodFactsSource({http.Client? client})
    : _client = client ?? http.Client() {
    // Open Food Facts bittet darum, dass sich Apps mit Namen melden.
    OpenFoodAPIConfiguration.userAgent = UserAgent(
      name: _appName,
      version: _appVersion,
    );
    OpenFoodAPIConfiguration.globalLanguages = const [
      OpenFoodFactsLanguage.GERMAN,
    ];
    OpenFoodAPIConfiguration.globalCountry = OpenFoodFactsCountry.GERMANY;
  }

  static const _appName = 'TrackingApp';
  static const _appVersion = '0.1.0';
  static const _timeout = Duration(seconds: 10);

  final http.Client _client;

  @override
  Future<List<RemoteSearchHit>> search(String query) async {
    final terms = buildSearchTerms(query);
    if (terms.isEmpty) return const [];

    final hits = await _searchRaw(terms.join(' '));
    // Mehrere Wörter, aber kein Treffer (z. B. Marke + Produkt, weil die
    // Marke anders indiziert ist): mit ODER erneut suchen.
    if (hits.isEmpty && terms.length > 1) {
      return _searchRaw(terms.join(' OR '));
    }
    return hits;
  }

  Future<List<RemoteSearchHit>> _searchRaw(String q) async {
    final uri = Uri.https('search.openfoodfacts.org', '/search', {
      'q': q,
      'langs': 'de',
      'boost_phrase': 'true',
      'page_size': '30',
      'fields': 'code,product_name,product_name_de,brands',
    });

    final http.Response response;
    try {
      response = await _client
          .get(uri, headers: {'User-Agent': '$_appName/$_appVersion'})
          .timeout(_timeout);
    } on TimeoutException catch (e) {
      throw RemoteFoodException(RemoteErrorKind.unavailable, e);
    } on SocketException catch (e) {
      throw RemoteFoodException(RemoteErrorKind.offline, e);
    } on http.ClientException catch (e) {
      throw RemoteFoodException(RemoteErrorKind.offline, e);
    }
    if (response.statusCode != 200) {
      throw RemoteFoodException(
        RemoteErrorKind.unavailable,
        'HTTP ${response.statusCode}',
      );
    }
    return parseSearchResponse(utf8.decode(response.bodyBytes));
  }

  @override
  Future<RemoteFood?> findByBarcode(String barcode) async {
    final ProductResultV3 result;
    try {
      result = await OpenFoodAPIClient.getProductV3(
        ProductQueryConfiguration(
          barcode,
          fields: const [
            ProductField.BARCODE,
            ProductField.NAME,
            ProductField.BRANDS,
            ProductField.QUANTITY,
            ProductField.SERVING_SIZE,
            ProductField.SERVING_QUANTITY,
            ProductField.NUTRIMENTS,
          ],
          language: OpenFoodFactsLanguage.GERMAN,
          version: ProductQueryVersion.v3,
        ),
      ).timeout(_timeout);
    } on TimeoutException catch (e) {
      throw RemoteFoodException(RemoteErrorKind.unavailable, e);
    } on SocketException catch (e) {
      throw RemoteFoodException(RemoteErrorKind.offline, e);
    } on http.ClientException catch (e) {
      throw RemoteFoodException(RemoteErrorKind.offline, e);
    } on FormatException catch (e) {
      // HTML-Fehlerseite statt JSON, z. B. bei Überlastung.
      throw RemoteFoodException(RemoteErrorKind.unavailable, e);
    }
    final product = result.product;
    return product == null ? null : _toRemoteFood(product);
  }

  /// Produkte ohne Namen oder Kalorienangabe sind fürs Tracken unbrauchbar.
  static RemoteFood? _toRemoteFood(Product p) {
    final barcode = p.barcode;
    final name = p.productName?.trim();
    final n = p.nutriments;
    final kcal = n?.getValue(Nutrient.energyKCal, PerSize.oneHundredGrams);
    if (barcode == null || name == null || name.isEmpty || kcal == null) {
      return null;
    }
    double value(Nutrient nutrient) =>
        n!.getValue(nutrient, PerSize.oneHundredGrams) ?? 0;

    final quantity = p.quantity?.toLowerCase() ?? '';
    final serving = p.servingQuantity;
    return RemoteFood(
      barcode: barcode,
      name: name,
      brand: cleanBrand(p.brands?.split(',').first),
      kcalPer100: kcal,
      proteinPer100: value(Nutrient.proteins),
      carbsPer100: value(Nutrient.carbohydrates),
      fatPer100: value(Nutrient.fat),
      isLiquid: RegExp(r'\d\s*(ml|cl|l)\b').hasMatch(quantity),
      servingGrams: serving != null && serving > 0 ? serving : null,
      servingLabel: p.servingSize?.trim(),
    );
  }
}

/// Wandelt die Eingabe in Suchbegriffe für search.openfoodfacts.org um.
///
/// - Sonderzeichen der Suchsprache werden entfernt.
/// - Jedes Wort beginnt groß: Der Index bewertet dann deutsche
///   Produktnamen besser (in Versuchen deutlich bessere Treffer).
/// - Wörter ab 4 Buchstaben bekommen `~`: Ein Tippfehler wird toleriert
///   („Haferflokken“ findet „Haferflocken“).
List<String> buildSearchTerms(String input) {
  return input
      .replaceAll(RegExp(r'[+\-&|!(){}\[\]^"~*?:\\/]'), ' ')
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .map((w) {
        final word = w[0].toUpperCase() + w.substring(1).toLowerCase();
        return word.length >= 4 ? '$word~' : word;
      })
      .toList();
}

/// Liest die Antwort von search.openfoodfacts.org. Treffer ohne Namen
/// werden übersprungen.
List<RemoteSearchHit> parseSearchResponse(String body) {
  final json = jsonDecode(body) as Map<String, dynamic>;
  final hits = (json['hits'] as List?) ?? const [];
  final result = <RemoteSearchHit>[];
  for (final hit in hits.cast<Map<String, dynamic>>()) {
    final code = hit['code'] as String?;
    final name = ((hit['product_name_de'] ?? hit['product_name']) as String?)
        ?.trim();
    if (code == null || name == null || name.isEmpty) continue;
    final brands = hit['brands'];
    final brand = brands is List && brands.isNotEmpty
        ? brands.first as String?
        : brands is String
        ? brands.split(',').first
        : null;
    result.add(
      RemoteSearchHit(barcode: code, name: name, brand: cleanBrand(brand)),
    );
  }
  return result;
}

/// „xx:bauck-hof“ → „Bauck hof“, „Ehrmann“ bleibt „Ehrmann“.
String? cleanBrand(String? raw) {
  var brand = raw?.trim();
  if (brand == null || brand.isEmpty) return null;
  brand = brand.replaceFirst(RegExp(r'^[a-z]{2}:'), '');
  if (!brand.contains(' ') &&
      brand.contains('-') &&
      brand == brand.toLowerCase()) {
    brand = brand.replaceAll('-', ' ');
  }
  return brand[0].toUpperCase() + brand.substring(1);
}
