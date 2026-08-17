import 'package:flutter_test/flutter_test.dart';
import 'package:dynamic_backend_bridge/dynamic_backend_bridge.dart';

class FakeDatabaseRepository implements DatabaseRepository {
  final Map<String, List<Map<String, dynamic>>> storage = {};

  @override
  Future<void> saveMap({
    required String collection,
    required String id,
    required Map<String, dynamic> data,
  }) async {
    storage.putIfAbsent(collection, () => []);
    storage[collection]!.removeWhere((item) => item['id'] == id || item['uuid'] == id);
    storage[collection]!.add({...data, if (id.isNotEmpty) 'id': id});
  }

  @override
  Future<void> saveMapBatch({
    required String collection,
    required List<Map<String, dynamic>> items,
  }) async {
    storage.putIfAbsent(collection, () => []);
    for (final item in items) {
      final id = item['id'] ?? item['uuid'];
      if (id != null) {
        storage[collection]!.removeWhere((x) => x['id'] == id || x['uuid'] == id);
      }
      storage[collection]!.add(Map<String, dynamic>.from(item));
    }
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
    List<Map<String, dynamic>> list = List.from(storage[collection] ?? []);
    if (filters != null && filters.isNotEmpty) {
      list = list.where((item) {
        return filters.every((filter) {
          final val = item[filter.field];
          final filterVal = filter.value is DateTime
              ? (filter.value as DateTime).toUtc().toIso8601String()
              : filter.value;
          final itemVal = val is DateTime
              ? val.toUtc().toIso8601String()
              : val;

          return switch (filter.operator) {
            FilterOperator.equal => itemVal == filterVal,
            FilterOperator.notEqual => itemVal != filterVal,
            FilterOperator.greaterThan => (itemVal as Comparable).compareTo(filterVal) > 0,
            FilterOperator.greaterThanOrEqual => (itemVal as Comparable).compareTo(filterVal) >= 0,
            FilterOperator.lessThan => (itemVal as Comparable).compareTo(filterVal) < 0,
            FilterOperator.lessThanOrEqual => (itemVal as Comparable).compareTo(filterVal) <= 0,
            FilterOperator.inFilter => (filter.value as List).contains(val),
          };
        });
      }).toList();
    }

    if (orderBy != null) {
      list.sort((a, b) {
        final valA = a[orderBy] as Comparable?;
        final valB = b[orderBy] as Comparable?;
        if (valA == null && valB == null) return 0;
        if (valA == null) return ascending ? -1 : 1;
        if (valB == null) return ascending ? 1 : -1;
        return ascending ? valA.compareTo(valB) : valB.compareTo(valA);
      });
    }

    final start = offset ?? 0;
    if (start >= list.length) return [];
    var end = list.length;
    if (limit != null) {
      end = (start + limit).clamp(0, list.length);
    }
    return list.sublist(start, end);
  }

  @override
  Stream<List<Map<String, dynamic>>> watchMap({
    required String collection,
    List<QueryFilter>? filters,
    List<String> primaryKey = const ['id'],
  }) {
    return Stream.value(storage[collection] ?? []);
  }

  @override
  Future<void> deleteMap({
    required String collection,
    required String id,
    String primaryKey = 'id',
  }) async {
    storage[collection]?.removeWhere(
      (item) => item[primaryKey]?.toString() == id,
    );
  }

  @override
  Future<void> deleteMapBatch({
    required String collection,
    required List<String> ids,
    String primaryKey = 'id',
  }) async {
    final idSet = ids.toSet();
    storage[collection]?.removeWhere(
      (item) => idSet.contains(item[primaryKey]?.toString()),
    );
  }
}

class SampleModel {
  final String uuid;
  final String name;
  final int age;
  final DateTime? createdAt;

  SampleModel({
    required this.uuid,
    required this.name,
    required this.age,
    this.createdAt,
  });
}

void main() {
  group('QueryFilter & TypedCollection Tests', () {
    late FakeDatabaseRepository repo;
    late TypedCollection<SampleModel> collection;

    setUp(() {
      repo = FakeDatabaseRepository();
      collection = TypedCollection<SampleModel>(
        repo: repo,
        collectionName: 'users',
        primaryKeyField: 'uuid',
        toMap: (item) => {
          'uuid': item.uuid,
          'name': item.name,
          'age': item.age,
          if (item.createdAt != null) 'created_at': item.createdAt!.toUtc().toIso8601String(),
        },
        fromMap: (map, id) => SampleModel(
          uuid: id,
          name: map['name'] as String,
          age: map['age'] as int,
          createdAt: map['created_at'] != null ? DateTime.parse(map['created_at']) : null,
        ),
      );
    });

    test('TypedCollection uses custom primaryKeyField (uuid)', () async {
      final user = SampleModel(uuid: 'usr-123', name: 'Alice', age: 30);
      await collection.save(user, user.uuid);

      final results = await collection.fetch();
      expect(results.length, equals(1));
      expect(results.first.uuid, equals('usr-123'));
      expect(results.first.name, equals('Alice'));
    });

    test('QueryFilter supports all operators including DateTime ranges', () async {
      final t1 = DateTime.utc(2026, 1, 1);
      final t2 = DateTime.utc(2026, 6, 1);
      final t3 = DateTime.utc(2026, 12, 1);

      await collection.save(
        SampleModel(uuid: '1', name: 'Alice', age: 20, createdAt: t1),
        '1',
      );
      await collection.save(
        SampleModel(uuid: '2', name: 'Bob', age: 30, createdAt: t2),
        '2',
      );
      await collection.save(
        SampleModel(uuid: '3', name: 'Charlie', age: 40, createdAt: t3),
        '3',
      );

      final gteResults = await collection.fetch(
        filters: [QueryFilter.gte('age', 30)],
      );
      expect(gteResults.length, equals(2));

      final lteResults = await collection.fetch(
        filters: [QueryFilter.lte('age', 20)],
      );
      expect(lteResults.length, equals(1));

      final neqResults = await collection.fetch(
        filters: [QueryFilter.neq('name', 'Bob')],
      );
      expect(neqResults.length, equals(2));

      final inResults = await collection.fetch(
        filters: [
          QueryFilter.inFilter('name', ['Alice', 'Charlie']),
        ],
      );
      expect(inResults.length, equals(2));

      // DateTime range filter test
      final dateRangeResults = await collection.fetch(
        filters: [
          QueryFilter.gte('created_at', DateTime.utc(2026, 5, 1)),
          QueryFilter.lte('created_at', DateTime.utc(2026, 12, 31)),
        ],
      );
      expect(dateRangeResults.length, equals(2));
      expect(dateRangeResults.map((e) => e.name), containsAll(['Bob', 'Charlie']));
    });

    test('Batch save and batch delete operations', () async {
      final users = [
        SampleModel(uuid: 'u1', name: 'User 1', age: 21),
        SampleModel(uuid: 'u2', name: 'User 2', age: 22),
        SampleModel(uuid: 'u3', name: 'User 3', age: 23),
      ];

      await collection.saveBatch(users);
      final all = await collection.fetch();
      expect(all.length, equals(3));

      await collection.deleteBatch(['u1', 'u3']);
      final remaining = await collection.fetch();
      expect(remaining.length, equals(1));
      expect(remaining.first.uuid, equals('u2'));
    });

    test('Server-side ordering, limit, and offset pagination', () async {
      await collection.saveBatch([
        SampleModel(uuid: '1', name: 'Alpha', age: 10),
        SampleModel(uuid: '2', name: 'Beta', age: 20),
        SampleModel(uuid: '3', name: 'Gamma', age: 30),
        SampleModel(uuid: '4', name: 'Delta', age: 40),
      ]);

      // Order by age descending
      final descResults = await collection.fetch(
        orderBy: 'age',
        ascending: false,
      );
      expect(descResults.map((u) => u.age).toList(), equals([40, 30, 20, 10]));

      // Pagination with limit
      final limitResults = await collection.fetch(
        orderBy: 'age',
        ascending: true,
        limit: 2,
      );
      expect(limitResults.map((u) => u.age).toList(), equals([10, 20]));

      // Pagination with limit and offset
      final page2 = await collection.fetch(
        orderBy: 'age',
        ascending: true,
        limit: 2,
        offset: 2,
      );
      expect(page2.map((u) => u.age).toList(), equals([30, 40]));
    });

    test('TypedCollection saveBatch embeds primaryKeyField using getId when omitted in toMap', () async {
      final collectionWithGetId = TypedCollection<SampleModel>(
        repo: repo,
        collectionName: 'users_without_id_in_map',
        primaryKeyField: 'uuid',
        toMap: (item) => {
          'name': item.name,
          'age': item.age,
        },
        fromMap: (map, id) => SampleModel(
          uuid: id,
          name: map['name'] as String,
          age: map['age'] as int,
        ),
        getId: (item) => item.uuid,
      );

      await collectionWithGetId.saveBatch([
        SampleModel(uuid: 'id-1', name: 'Item 1', age: 25),
        SampleModel(uuid: 'id-2', name: 'Item 2', age: 35),
      ]);

      final saved = await collectionWithGetId.fetch();
      expect(saved.length, equals(2));
      expect(saved.map((s) => s.uuid).toSet(), equals({'id-1', 'id-2'}));
    });
  });
}
