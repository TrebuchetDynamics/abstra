import 'dart:convert';
import 'dart:io';

import 'package:ergo/core/content/bundled_content_pack_loader.dart';
import 'package:ergo/core/content/bundled_curriculum_bootstrapper.dart';
import 'package:ergo/core/models/concept_relationship.dart';
import 'package:ergo/core/models/exercise.dart';
import 'package:ergo/l10n/l10n.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _readCatalog(String locale) => jsonDecode(
      File('lib/l10n/app_$locale.arb').readAsStringSync(),
    ) as Map<String, dynamic>;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final en = lookupAppLocalizations(const Locale('en'));
  final es = lookupAppLocalizations(const Locale('es'));

  test('English and Spanish have the same messages and ICU arguments', () {
    final english = _readCatalog('en');
    final spanish = _readCatalog('es');
    expect(english['@@locale'], 'en');
    expect(spanish['@@locale'], 'es');
    expect(spanish.keys.toSet(), english.keys.toSet());
    final argument = RegExp(r'\{([a-zA-Z]\w*)(?=[,}])');
    for (final key in english.keys.where((key) => !key.startsWith('@'))) {
      final placeholders = english['@$key']?['placeholders'] as Map? ?? {};
      expect(spanish['@$key']?['placeholders'] ?? {}, placeholders,
          reason: key);
      for (final catalog in [english, spanish]) {
        final message = catalog[key] as String;
        expect(message.trim(), isNotEmpty, reason: key);
        expect(argument.allMatches(message).map((m) => m[1]).toSet(),
            placeholders.keys.toSet(),
            reason: '$key — $message');
      }
    }
  });

  test('independent plurals work for zero, one and many', () {
    expect(en.graphCount(1, 0), '1 concept · 0 connections');
    expect(en.graphCount(2, 1), '2 concepts · 1 connection');
    expect(es.graphCount(1, 2), '1 concepto · 2 relaciones');
    expect(es.graphCount(0, 1), '0 conceptos · 1 relación');
    expect(es.correctTotal(1, 1), '1 respuesta correcta de 1');
    expect(es.correctTotal(0, 2), '0 respuestas correctas de 2');
  });

  test('all pack domains, applications, tags and graph prompts have labels',
      () async {
    final loader = BundledContentPackLoader(bundle: rootBundle);
    final slugs = <String>{};
    final kinds = <String>{};
    for (final root in BundledCurriculumBootstrapper.defaultPackRoots) {
      final pack = await loader.load(root);
      for (final concept in pack.concepts) {
        slugs.addAll(
            [...concept.domains, ...concept.applications, ...concept.tags]);
      }
      for (final exercise in pack.exercises) {
        slugs.addAll([...exercise.domains, ...exercise.transferDomains]);
        final kind = exercise.payload['missing_kind'];
        if (kind is String) kinds.add(kind);
      }
    }
    expect(slugs, isNotEmpty);
    expect(kinds, isNotEmpty);
    for (final labels in [en, es]) {
      for (final slug in slugs) {
        expect(labels.term(slug), isNotNull, reason: slug);
        expect(labels.domainLabel(slug), isNot(contains('_')), reason: slug);
      }
      for (final kind in kinds) {
        expect(labels.missingGraphItem(kind), isNot(labels.missingElement),
            reason: kind);
      }
      for (final type in ExerciseType.values) {
        expect(labels.exerciseLabel(type), isNotEmpty);
      }
      for (final type in ConceptRelationshipType.values) {
        expect(labels.relationship(type), isNotEmpty);
        expect(labels.relationship(type, outgoing: false), isNotEmpty);
      }
      expect(labels.domainLabel('future_domain'), labels.otherDomain);
    }
    expect(en.domainLabel('logic'), 'Logic');
    expect(es.domainLabel('logic'), 'Lógica');
    expect(es.choiceLabel('yes'), 'Sí');
    expect(es.choiceLabel('free text'), 'free text');
  });

  test('Android advertises only English while preview content is incomplete',
      () {
    const root = 'android/app/src/main';
    expect(File('$root/AndroidManifest.xml').readAsStringSync(),
        contains('android:localeConfig="@xml/locales_config"'));
    final config = File('$root/res/xml/locales_config.xml').readAsStringSync();
    expect(
        RegExp(r'android:name="([^"]+)"').allMatches(config).map((m) => m[1]),
        ['en']);
  });
}
