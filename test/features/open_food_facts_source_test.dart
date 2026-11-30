import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tracking_app/features/foods/data/food_remote_source.dart';

String hitsJson(List<Map<String, Object?>> hits) =>
    jsonEncode({'hits': hits, 'count': hits.length});

void main() {
  group('buildSearchTerms', () {
    test('Großschreibung und Tippfehler-Toleranz ab 4 Buchstaben', () {
      expect(buildSearchTerms('skyr'), ['Skyr~']);
      expect(buildSearchTerms('SKYR natur'), ['Skyr~', 'Natur~']);
      expect(buildSearchTerms('ei'), ['Ei']);
    });

    test('entfernt Sonderzeichen der Suchsprache', () {
      expect(buildSearchTerms('  "Quark" (mager)*  '), ['Quark~', 'Mager~']);
      expect(buildSearchTerms('~!?'), isEmpty);
    });
  });

  test('parseSearchResponse bevorzugt deutsche Namen und säubert Marken', () {
    final hits = parseSearchResponse(
      hitsJson([
        {
          'code': '1',
          'product_name': 'Oat flakes',
          'product_name_de': 'Haferflocken',
          'brands': ['xx:bauck-hof', 'xx:bauckhof'],
        },
        {'code': '2', 'product_name': 'Skyr', 'brands': 'Ehrmann, Andere'},
        {'code': '3', 'product_name': null},
        {'product_name': 'ohne Barcode'},
      ]),
    );
    expect(hits, hasLength(2));
    expect(hits[0].name, 'Haferflocken');
    expect(hits[0].brand, 'Bauck hof');
    expect(hits[1].brand, 'Ehrmann');
  });

  group('OpenFoodFactsSource.search', () {
    test('sucht erneut mit ODER, wenn mehrere Wörter nichts finden', () async {
      final queries = <String>[];
      final source = OpenFoodFactsSource(
        client: MockClient((request) async {
          final q = request.url.queryParameters['q']!;
          queries.add(q);
          final hits = q.contains(' OR ')
              ? [
                  {'code': '1', 'product_name': 'Skyr Vanille'},
                ]
              : <Map<String, Object?>>[];
          return http.Response(hitsJson(hits), 200);
        }),
      );

      final result = await source.search('ehrmann skyr');
      expect(queries, ['Ehrmann~ Skyr~', 'Ehrmann~ OR Skyr~']);
      expect(result.single.name, 'Skyr Vanille');
    });

    test('Serverfehler wird als „nicht erreichbar“ gemeldet', () async {
      final source = OpenFoodFactsSource(
        client: MockClient((_) async => http.Response('<html>', 503)),
      );
      await expectLater(
        source.search('skyr'),
        throwsA(
          isA<RemoteFoodException>().having(
            (e) => e.kind,
            'kind',
            RemoteErrorKind.unavailable,
          ),
        ),
      );
    });

    test('fehlendes Netz wird als „offline“ gemeldet', () async {
      final source = OpenFoodFactsSource(
        client: MockClient(
          (_) async => throw const SocketException('Failed host lookup'),
        ),
      );
      await expectLater(
        source.search('skyr'),
        throwsA(
          isA<RemoteFoodException>().having(
            (e) => e.kind,
            'kind',
            RemoteErrorKind.offline,
          ),
        ),
      );
    });
  });
}
