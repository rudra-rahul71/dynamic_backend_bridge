import 'dart:async';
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

dynamic _serializeFilterValue(dynamic value) {
  if (value is DateTime) {
    return value.toUtc().toIso8601String();
  }
  if (value is List) {
    return value.map((item) {
      if (item is DateTime) return item.toUtc().toIso8601String();
      return item;
    }).toList();
  }
  return value;
}

class SupabaseDatabaseImpl implements DatabaseRepository {
  final SupabaseClient client;
  final String schema;

  SupabaseDatabaseImpl({required this.client, this.schema = 'public'});

  SupabaseQueryBuilder _from(String collection) {
    return schema == 'public'
        ? client.from(collection)
        : client.schema(schema).from(collection);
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
    await _from(collection).upsert(payload);
  }

  @override
  Future<void> saveMapBatch({
    required String collection,
    required List<Map<String, dynamic>> items,
  }) async {
    if (items.isEmpty) return;
    final payloads = items.map((data) => _serializeDateTimes(data)).toList();
    await _from(collection).upsert(payloads);
  }

  @override
  Future<List<Map<String, dynamic>>> fetchMap({
    required String collection,
    List<QueryFilter>? filters,
    String? orderBy,
    bool ascending = true,
    int? limit,
    int? offset,
  }) async {
    dynamic query = _from(collection).select();
    if (filters != null && filters.isNotEmpty) {
      for (final filter in filters) {
        final val = _serializeFilterValue(filter.value);
        query = switch (filter.operator) {
          FilterOperator.equal => query.eq(filter.field, val),
          FilterOperator.notEqual => query.neq(filter.field, val),
          FilterOperator.greaterThan => query.gt(filter.field, val),
          FilterOperator.greaterThanOrEqual => query.gte(
            filter.field,
            val,
          ),
          FilterOperator.lessThan => query.lt(filter.field, val),
          FilterOperator.lessThanOrEqual => query.lte(
            filter.field,
            val,
          ),
          FilterOperator.inFilter => query.inFilter(
            filter.field,
            val as List,
          ),
        };
      }
    }
    if (orderBy != null) {
      query = query.order(orderBy, ascending: ascending);
    }
    if (offset != null && limit != null) {
      query = query.range(offset, offset + limit - 1);
    } else if (limit != null) {
      query = query.limit(limit);
    }

    final List response = await query;
    return response
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  @override
  Stream<List<Map<String, dynamic>>> watchMap({
    required String collection,
    List<QueryFilter>? filters,
    List<String> primaryKey = const ['id'],
  }) {
    dynamic filterBuilder = _from(collection).stream(primaryKey: primaryKey);

    if (filters != null && filters.isNotEmpty) {
      for (final filter in filters) {
        final val = _serializeFilterValue(filter.value);
        filterBuilder = switch (filter.operator) {
          FilterOperator.equal => filterBuilder.eq(filter.field, val),
          FilterOperator.notEqual => filterBuilder.neq(
            filter.field,
            val,
          ),
          FilterOperator.greaterThan => filterBuilder.gt(
            filter.field,
            val,
          ),
          FilterOperator.greaterThanOrEqual => filterBuilder.gte(
            filter.field,
            val,
          ),
          FilterOperator.lessThan => filterBuilder.lt(
            filter.field,
            val,
          ),
          FilterOperator.lessThanOrEqual => filterBuilder.lte(
            filter.field,
            val,
          ),
          FilterOperator.inFilter => filterBuilder.inFilter(
            filter.field,
            val as List,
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

  @override
  Future<void> deleteMap({
    required String collection,
    required String id,
    String primaryKey = 'id',
  }) async {
    final parsedId = int.tryParse(id) ?? id;
    await _from(collection).delete().eq(primaryKey, parsedId);
  }

  @override
  Future<void> deleteMapBatch({
    required String collection,
    required List<String> ids,
    String primaryKey = 'id',
  }) async {
    if (ids.isEmpty) return;
    final parsedIds = ids.map((id) => int.tryParse(id) ?? id).toList();
    await _from(collection).delete().inFilter(primaryKey, parsedIds);
  }
}
