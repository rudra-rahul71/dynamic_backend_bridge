import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'database_repository.dart';
import 'query_filter.dart';

Map<String, dynamic> _serializeDateTimes(Map<String, dynamic> map) {
  final result = <String, dynamic>{};
  map.forEach((key, value) {
    if (value is DateTime) {
      result[key] = value.toUtc().toIso8601String();
    } else if (value is Map) {
      result[key] = _serializeDateTimes(Map<String, dynamic>.from(value));
    } else if (value is List) {
      result[key] = value.map((item) {
        if (item is DateTime) return item.toUtc().toIso8601String();
        if (item is Map) {
          return _serializeDateTimes(Map<String, dynamic>.from(item));
        }
        return item;
      }).toList();
    } else {
      result[key] = value;
    }
  });
  return result;
}

bool _isTransientError(dynamic error) {
  if (error == null) return false;
  if (error is TimeoutException) return true;
  if (!kIsWeb) {
    if (error is SocketException ||
        error is HttpException ||
        error is WebSocketException ||
        error is HandshakeException) {
      return true;
    }
  }
  if (error is PostgrestException) {
    if (error.code == 'PGRST303') return true;
    final message = error.message.toLowerCase();
    if (message.contains('jwt issued at future') ||
        message.contains('jwserror') ||
        message.contains('jwt expired')) {
      return true;
    }
    final details = error.details?.toString().toLowerCase() ?? '';
    if (details.contains('unauthorized')) {
      return true;
    }
  }

  final errStr = error.toString().toLowerCase();
  final errType = error.runtimeType.toString().toLowerCase();
  if (errType.contains('socketexception') ||
      errType.contains('timeoutexception') ||
      errType.contains('clientexception') ||
      errType.contains('websocketexception') ||
      errType.contains('handshakeexception') ||
      errType.contains('httpexception')) {
    return true;
  }

  if (errStr.contains('jwt issued at future') ||
      errStr.contains('pgrst303') ||
      errStr.contains('jwserror') ||
      errStr.contains('jwt expired') ||
      errStr.contains('socketexception') ||
      errStr.contains('connection refused') ||
      errStr.contains('failed host lookup') ||
      errStr.contains('network is unreachable') ||
      errStr.contains('connection reset') ||
      errStr.contains('clientexception') ||
      errStr.contains('websocketexception') ||
      errStr.contains('handshakeexception') ||
      errStr.contains('timeoutexception')) {
    return true;
  }
  return false;
}

class SupabaseDatabaseImpl implements DatabaseRepository {
  final SupabaseClient client;
  final String schema;

  SupabaseDatabaseImpl({required this.client, this.schema = 'public'});

  @visibleForTesting
  static bool isTransientError(dynamic error) => _isTransientError(error);

  SupabaseQueryBuilder _from(String collection) {
    return schema == 'public'
        ? client.from(collection)
        : client.schema(schema).from(collection);
  }

  Future<T> _retry<T>(Future<T> Function() action, {int maxAttempts = 3}) async {
    int attempt = 0;
    while (true) {
      attempt++;
      try {
        return await action();
      } catch (e) {
        if (attempt >= maxAttempts || !_isTransientError(e)) {
          rethrow;
        }
        await Future.delayed(Duration(milliseconds: 250 * attempt));
      }
    }
  }

  @override
  Future<void> saveMap({
    required String collection,
    required String id,
    required Map<String, dynamic> data,
  }) async {
    final payload = _serializeDateTimes(data);
    if (id.isNotEmpty && !payload.containsKey('id')) {
      payload['id'] = id;
    }
    await _retry(() => _from(collection).upsert(payload));
  }

  @override
  Future<List<Map<String, dynamic>>> fetchMap({
    required String collection,
    List<QueryFilter>? filters,
  }) async {
    return _retry(() async {
      dynamic query = _from(collection).select();
      if (filters != null && filters.isNotEmpty) {
        for (final filter in filters) {
          query = switch (filter.operator) {
            FilterOperator.equal => query.eq(filter.field, filter.value),
            FilterOperator.notEqual => query.neq(filter.field, filter.value),
            FilterOperator.greaterThan => query.gt(filter.field, filter.value),
            FilterOperator.greaterThanOrEqual => query.gte(
              filter.field,
              filter.value,
            ),
            FilterOperator.lessThan => query.lt(filter.field, filter.value),
            FilterOperator.lessThanOrEqual => query.lte(
              filter.field,
              filter.value,
            ),
            FilterOperator.inFilter => query.inFilter(
              filter.field,
              filter.value as List,
            ),
          };
        }
      }
      final List response = await query;
      return response
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
    });
  }

  @override
  Stream<List<Map<String, dynamic>>> watchMap({
    required String collection,
    List<QueryFilter>? filters,
    List<String> primaryKey = const ['id'],
  }) {
    StreamSubscription? subscription;
    Timer? retryTimer;
    int retryCount = 0;
    late StreamController<List<Map<String, dynamic>>> controller;

    Stream<List<Map<String, dynamic>>> buildSourceStream() {
      dynamic filterBuilder = _from(collection).stream(primaryKey: primaryKey);

      if (filters != null && filters.isNotEmpty) {
        for (final filter in filters) {
          filterBuilder = switch (filter.operator) {
            FilterOperator.equal => filterBuilder.eq(
              filter.field,
              filter.value,
            ),
            FilterOperator.notEqual => filterBuilder.neq(
              filter.field,
              filter.value,
            ),
            FilterOperator.greaterThan => filterBuilder.gt(
              filter.field,
              filter.value,
            ),
            FilterOperator.greaterThanOrEqual => filterBuilder.gte(
              filter.field,
              filter.value,
            ),
            FilterOperator.lessThan => filterBuilder.lt(
              filter.field,
              filter.value,
            ),
            FilterOperator.lessThanOrEqual => filterBuilder.lte(
              filter.field,
              filter.value,
            ),
            FilterOperator.inFilter => filterBuilder.inFilter(
              filter.field,
              filter.value as List,
            ),
          };
        }
      }

      return (filterBuilder as Stream).map(
        (list) => (list as List)
            .map((map) => Map<String, dynamic>.from(map as Map))
            .toList(),
      );
    }

    void subscribe() {
      if (controller.isClosed) return;
      subscription?.cancel();
      subscription = null;

      try {
        final stream = buildSourceStream();
        subscription = stream.listen(
          (data) {
            retryCount = 0;
            if (!controller.isClosed) {
              controller.add(data);
            }
          },
          onError: (error, stackTrace) {
            if (_isTransientError(error) && retryCount < 10) {
              retryCount++;
              final delayMs = (250 * retryCount).clamp(250, 3000);
              subscription?.cancel();
              subscription = null;
              retryTimer?.cancel();
              retryTimer = Timer(Duration(milliseconds: delayMs), () {
                if (!controller.isClosed && controller.hasListener) {
                  subscribe();
                }
              });
            } else {
              if (!controller.isClosed) {
                controller.addError(error, stackTrace);
              }
            }
          },
          cancelOnError: false,
        );
      } catch (e, st) {
        if (_isTransientError(e) && retryCount < 10) {
          retryCount++;
          final delayMs = (250 * retryCount).clamp(250, 3000);
          retryTimer?.cancel();
          retryTimer = Timer(Duration(milliseconds: delayMs), () {
            if (!controller.isClosed && controller.hasListener) {
              subscribe();
            }
          });
        } else {
          if (!controller.isClosed) {
            controller.addError(e, st);
          }
        }
      }
    }

    void cancel() {
      retryTimer?.cancel();
      retryTimer = null;
      subscription?.cancel();
      subscription = null;
    }

    controller = StreamController<List<Map<String, dynamic>>>.broadcast(
      onListen: () {
        subscribe();
      },
      onCancel: () {
        cancel();
      },
    );

    return controller.stream;
  }

  @override
  Future<void> deleteMap({
    required String collection,
    required String id,
    String primaryKey = 'id',
  }) async {
    final parsedId = int.tryParse(id) ?? id;
    await _retry(
      () => _from(collection).delete().eq(primaryKey, parsedId),
    );
  }
}
