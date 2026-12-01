import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The three ARB files must stay in step: same keys, alphabetical, valid
/// prefixes, and the same placeholders in every language.
void main() {
  const languages = <String>['en', 'fr', 'ar'];
  const prefixes = <String>[
    'appName',
    'auth_',
    'common_',
    'dashboard_',
    'errors_',
    'notifications_',
    'onboarding_',
    'progress_',
    'settings_',
    'tasks_',
    'teams_',
  ];

  Map<String, dynamic> load(String lang) {
    final text = File('lib/l10n/app_$lang.arb').readAsStringSync();
    return jsonDecode(text) as Map<String, dynamic>;
  }

  List<String> messageKeys(Map<String, dynamic> arb) =>
      arb.keys.where((k) => !k.startsWith('@')).toList();

  final arbs = {for (final l in languages) l: load(l)};

  test('all languages have identical message keys', () {
    final en = messageKeys(arbs['en']!).toSet();
    for (final lang in languages) {
      final keys = messageKeys(arbs[lang]!).toSet();
      expect(keys.difference(en), isEmpty, reason: '$lang has extra keys');
      expect(en.difference(keys), isEmpty, reason: '$lang is missing keys');
    }
  });

  test('message keys are alphabetical', () {
    for (final lang in languages) {
      final keys = messageKeys(arbs[lang]!);
      final sorted = [...keys]..sort();
      expect(keys, sorted, reason: 'app_$lang.arb is not alphabetical');
    }
  });

  test('every key uses a known prefix', () {
    for (final key in messageKeys(arbs['en']!)) {
      expect(
        prefixes.any(key.startsWith),
        isTrue,
        reason: '$key has no known prefix',
      );
    }
  });

  test('every English placeholder is used in every translation', () {
    for (final key in messageKeys(arbs['en']!)) {
      final meta = arbs['en']!['@$key'];
      if (meta is! Map<String, dynamic>) continue;
      final ph = meta['placeholders'];
      if (ph is! Map<String, dynamic>) continue;
      for (final lang in languages) {
        final text = arbs[lang]![key] as String;
        for (final name in ph.keys) {
          expect(
            text.contains('{$name}') || text.contains('{$name,'),
            isTrue,
            reason: 'app_$lang.arb: $key does not use {$name}',
          );
        }
      }
    }
  });

  test('Arabic plurals define every category', () {
    for (final key in messageKeys(arbs['ar']!)) {
      final text = arbs['ar']![key] as String;
      if (!text.contains(', plural,')) continue;
      for (final category in ['zero', 'one', 'two', 'few', 'many', 'other']) {
        expect(
          text.contains('$category{'),
          isTrue,
          reason: '$key is missing the $category category',
        );
      }
    }
  });
}
