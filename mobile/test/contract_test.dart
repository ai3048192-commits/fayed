// Client <-> server contract tests: every RPC the app calls must exist in the
// Supabase migrations with exactly the parameter names the app sends, and
// every UI string must exist in both languages.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:fayed/data/repositories/storage_repository.dart';
import 'package:flutter_test/flutter_test.dart';

/// RPC name -> parameter names, parsed from the SQL migrations.
Map<String, Set<String>> sqlFunctions(String sql) {
  final out = <String, Set<String>>{};
  final re = RegExp(r'create (?:or replace )?function public\.(\w+)\s*\(([^)]*)\)', caseSensitive: false);
  for (final m in re.allMatches(sql)) {
    out[m[1]!] = RegExp(r'(p_\w+)').allMatches(m[2]!).map((x) => x[1]!).toSet();
  }
  return out;
}

/// RPC calls in the Dart sources: `rpc('name', {'p_a': .., 'p_b': ..})`.
Map<String, Set<String>> dartCalls(String dart) {
  final out = <String, Set<String>>{};
  final re = RegExp(r"rpc\('(\w+)'(?:,\s*\{(.*?)\}\))?", dotAll: true);
  for (final m in re.allMatches(dart)) {
    final params = RegExp(r"'(p_\w+)'\s*:").allMatches(m[2] ?? '').map((x) => x[1]!).toSet();
    out.putIfAbsent(m[1]!, () => {}).addAll(params);
  }
  return out;
}

void main() {
  final sql = Directory('../supabase/migrations')
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.sql'))
      .map((f) => f.readAsStringSync())
      .join('\n');
  final dart = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .map((f) => f.readAsStringSync())
      .join('\n');

  test('ARB files define the same keys and placeholders', () {
    final ar = jsonDecode(File('lib/l10n/app_ar.arb').readAsStringSync()) as Map<String, dynamic>;
    final en = jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync()) as Map<String, dynamic>;
    Set<String> keys(Map<String, dynamic> m) => m.keys.where((k) => !k.startsWith('@')).toSet();
    expect(keys(en).difference(keys(ar)), isEmpty, reason: 'keys only in English');
    expect(keys(ar).difference(keys(en)), isEmpty, reason: 'keys only in Arabic');
    for (final k in keys(ar)) {
      final pa = RegExp(r'\{(\w+)\}').allMatches(ar[k] as String).map((m) => m[1]).toSet();
      final pe = RegExp(r'\{(\w+)\}').allMatches(en[k] as String).map((m) => m[1]).toSet();
      expect(pe, pa, reason: 'placeholders differ for $k');
    }
  });

  test('every RPC the app calls exists with the same parameter names', () {
    final fns = sqlFunctions(sql);
    final calls = dartCalls(dart);
    expect(calls, isNotEmpty);
    for (final e in calls.entries) {
      expect(fns.keys, contains(e.key), reason: 'RPC ${e.key} is not defined in supabase/migrations');
      expect(e.value.difference(fns[e.key]!), isEmpty, reason: 'unknown parameters for ${e.key}');
    }
  });

  test('the app never writes state columns directly', () {
    // Status changes go through RPCs only; the table grants would refuse them anyway.
    expect(RegExp(r"\.update\(\{[^}]*'(status|account_status|role|verified)'").hasMatch(dart), isFalse);
    // Secret keys: `sb_secret_...`, or a JWT whose payload says service_role
    // ("c2VydmljZV9yb2xl" is base64 for "service_role").
    expect(RegExp(r'sb_secret_|c2VydmljZV9yb2xl').hasMatch(dart), isFalse, reason: 'never ship a secret key');
  });

  test('rejects files whose content is not an allowed type', () {
    final html = Uint8List.fromList(utf8.encode('<html><script>alert(1)</script></html>'));
    expect(UploadFile.fromNameAndBytes('rx.jpg', html), isNull);
    final pdf = Uint8List.fromList([0x25, 0x50, 0x44, 0x46, ...List.filled(20, 0)]);
    expect(UploadFile.fromNameAndBytes('x.bin', pdf)?.contentType, 'application/pdf');
  });

}
