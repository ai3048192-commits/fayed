import 'dart:async';
import 'dart:math' as math;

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
  ///
  /// Network behaviour (slow connections, many users):
  ///  * one fetch at a time: a change that arrives mid-fetch queues exactly one
  ///    more fetch, so responses can never land out of order (stale data);
  ///  * no duplicate fetch when the channel first connects right after the
  ///    initial load; a later re-subscribe (after offline) still catches up;
  ///  * tables watched without a filter (shared by every client, e.g. the
  ///    catalog) wait a random extra delay, so one change does not make every
  ///    phone refetch in the same instant.
  Stream<T> live<T>(String table, Future<T> Function() fetch, {(String, String)? filter}) {
    late final StreamController<T> controller;
    RealtimeChannel? channel;
    Timer? debounce;
    var closed = false;
    var loading = false;
    var again = false;
    var subscribedOnce = false;
    DateTime? firstLoadAt;

    Future<void> load() async {
      if (closed) return;
      if (loading) {
        again = true;
        return;
      }
      loading = true;
      firstLoadAt ??= DateTime.now();
      do {
        again = false;
        try {
          final v = await fetch();
          if (!closed) controller.add(v);
        } catch (e, st) {
          if (!closed) controller.addError(AppFailure.from(e, st), st);
        }
      } while (again && !closed);
      loading = false;
    }

    final debounceFor = filter == null
        ? Duration(milliseconds: 400 + math.Random().nextInt(1600))
        : const Duration(milliseconds: 250);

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
                debounce = Timer(debounceFor, load);
              },
            )
          ..subscribe((status, _) {
            if (status != RealtimeSubscribeStatus.subscribed) return;
            // First connect: the initial load already covers it, unless the
            // join took long enough that a change may have slipped between.
            // Any later subscribe is a reconnect: catch up on missed changes.
            final first = !subscribedOnce;
            subscribedOnce = true;
            final started = firstLoadAt;
            if (!first || started == null || DateTime.now().difference(started) > const Duration(seconds: 3)) {
              load();
            }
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
