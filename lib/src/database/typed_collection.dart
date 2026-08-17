import 'database_repository.dart';
import 'query_filter.dart';

class TypedCollection<T> {
  final DatabaseRepository _repo;
  final String collectionName;
  final String primaryKeyField;
  final Map<String, dynamic> Function(T) toMap;
  final T Function(Map<String, dynamic> map, String id) fromMap;
  final String Function(T)? getId;

  TypedCollection({
    required DatabaseRepository repo,
    required this.collectionName,
    this.primaryKeyField = 'id',
    required this.toMap,
    required this.fromMap,
    this.getId,
  }) : _repo = repo;

  /// Saves a single item with [id].
  Future<void> save(T item, String id) {
    return _repo.saveMap(collection: collectionName, id: id, data: toMap(item));
  }

  /// Saves multiple items in a single batch operation.
  Future<void> saveBatch(List<T> items) {
    if (items.isEmpty) return Future.value();
    final payload = items.map((item) {
      final map = Map<String, dynamic>.from(toMap(item));
      if (getId != null) {
        final id = getId!(item);
        if (id.isNotEmpty && !map.containsKey(primaryKeyField)) {
          map[primaryKeyField] = id;
        }
      }
      return map;
    }).toList();
    return _repo.saveMapBatch(collection: collectionName, items: payload);
  }

  /// Fetches items matching [filters], with optional [orderBy], [ascending], [limit], and [offset].
  Future<List<T>> fetch({
    List<QueryFilter>? filters,
    String? orderBy,
    bool ascending = true,
    int? limit,
    int? offset,
  }) async {
    final list = await _repo.fetchMap(
      collection: collectionName,
      filters: filters,
      orderBy: orderBy,
      ascending: ascending,
      limit: limit,
      offset: offset,
    );
    return list
        .map((map) => fromMap(map, map[primaryKeyField]?.toString() ?? ''))
        .toList();
  }

  /// Watches items matching [filters] in realtime.
  Stream<List<T>> watch({List<QueryFilter>? filters}) {
    return _repo
        .watchMap(
          collection: collectionName,
          filters: filters,
          primaryKey: [primaryKeyField],
        )
        .map(
          (list) => list
              .map(
                (map) => fromMap(map, map[primaryKeyField]?.toString() ?? ''),
              )
              .toList(),
        );
  }

  /// Deletes a single item by [id].
  Future<void> delete(String id) {
    return _repo.deleteMap(
      collection: collectionName,
      id: id,
      primaryKey: primaryKeyField,
    );
  }

  /// Deletes multiple items by [ids] in a single batch operation.
  Future<void> deleteBatch(List<String> ids) {
    if (ids.isEmpty) return Future.value();
    return _repo.deleteMapBatch(
      collection: collectionName,
      ids: ids,
      primaryKey: primaryKeyField,
    );
  }
}
