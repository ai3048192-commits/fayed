import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors/app_failure.dart';
export '../models.dart' show Json;

typedef Rows = List<Map<String, dynamic>>;

/// Shared Supabase helpers.
///
/// Writes never touch tables directly for state changes: they call the
/// database's RPC functions, which check the role, the allowed transition,
/// write the audit log and send notifications in one transaction.
mixin SupabaseGuards {
  SupabaseClient get db;

  Future<T> guard<T>(Future<T> Function() f) async {
    try {
      return await f();
    } catch (e, st) {
      throw AppFailure.from(e, st);
    }
  }

  /// Calls an RPC and converts errors into [AppFailure].
  Future<dynamic> rpc(String fn, [Map<String, dynamic>? params]) => guard(() => db.rpc(fn, params: params));

  /// A live query: runs [fetch] now and again whenever a row of [table]
  /// changes (Realtime, filtered by RLS on the server). [filter] narrows the
  /// change feed to one column value, e.g. `('user_id', uid)`.
  Stream<T> live<T>(String table, Future<T> Function() fetch, {(String, String)? filter}) {
    late final StreamController<T> controller;
    RealtimeChannel? channel;
    Timer? debounce;
    var closed = false;

    Future<void> load() async {
      try {
        final v = await fetch();
        if (!closed) controller.add(v);
      } catch (e, st) {
        if (!closed) controller.addError(AppFailure.from(e, st), st);
      }
    }

    controller = StreamController<T>(
      onListen: () {
        load();
        final name = 'live:$table:${filter?.$1}:${filter?.$2}:${DateTime.now().microsecondsSinceEpoch}';
        channel = db.channel(name).onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              table: table,
              filter: filter == null
                  ? null
                  : PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: filter.$1, value: filter.$2),
              callback: (_) {
                debounce?.cancel();
                debounce = Timer(const Duration(milliseconds: 250), load);
              },
            )
          ..subscribe((status, _) {
            // After a reconnect, catch up on anything missed while offline.
            if (status == RealtimeSubscribeStatus.subscribed) load();
          });
      },
      onCancel: () async {
        closed = true;
        debounce?.cancel();
        final c = channel;
        if (c != null) await db.removeChannel(c);
      },
    );
    return controller.stream;
  }
}

DateTime? ts(Object? v) => v is String ? DateTime.tryParse(v)?.toLocal() : null;
