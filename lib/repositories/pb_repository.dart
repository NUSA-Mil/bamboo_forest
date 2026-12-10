import 'package:dio/dio.dart';
import '../core/api_client.dart';

class PaginatedResult<T> {
  final List<T> items;
  final int page;
  final int perPage;
  final int totalItems;
  final int totalPages;

  const PaginatedResult({
    required this.items,
    required this.page,
    required this.perPage,
    required this.totalItems,
    required this.totalPages,
  });
}

class PbRepository<T> {
  final Dio dio;
  final String collection;
  final T Function(Map<String, dynamic> json) fromJson;
  final String? defaultExpand;

  PbRepository({
    required this.dio,
    required this.collection,
    required this.fromJson,
    this.defaultExpand,
  });

  String get _recordsPath => '/api/collections/$collection/records';

  Future<PaginatedResult<T>> getList({
    int page = 1,
    int perPage = 10,
    String? filter,
    String? sort,
    String? expand,
    bool includeDeleted = false,
  }) async {
    try {
      final filters = <String>[];
      if (!includeDeleted) {
        filters.add('deletedAt = ""');
      }
      if (filter != null && filter.trim().isNotEmpty) {
        filters.add('($filter)');
      }

      final query = <String, dynamic>{'page': page, 'perPage': perPage};
      if (filters.isNotEmpty) {
        query['filter'] = filters.join(' && ');
      }
      if (sort != null && sort.trim().isNotEmpty) {
        query['sort'] = sort;
      }
      final effectiveExpand = expand ?? defaultExpand;
      if (effectiveExpand != null && effectiveExpand.isNotEmpty) {
        query['expand'] = effectiveExpand;
      }

      final response = await dio.get<dynamic>(
        _recordsPath,
        queryParameters: query,
      );
      final data = response.data as Map<String, dynamic>;
      final rawItems = data['items'] as List<dynamic>? ?? const [];

      final parsedItems = <T>[];
      for (final raw in rawItems) {
        if (raw is Map<String, dynamic>) {
          parsedItems.add(fromJson(raw));
        }
      }

      return PaginatedResult<T>(
        items: parsedItems,
        page: (data['page'] as num?)?.toInt() ?? page,
        perPage: (data['perPage'] as num?)?.toInt() ?? perPage,
        totalItems: (data['totalItems'] as num?)?.toInt() ?? parsedItems.length,
        totalPages: (data['totalPages'] as num?)?.toInt() ?? 1,
      );
    } on DioException catch (e) {
      throw ApiClient.mapDioError(e);
    }
  }

  /// Загрузка всех активных записей (удобно для справочников и выпадающих списков)
  Future<List<T>> getAll({
    String? filter,
    String? sort,
    String? expand,
    bool includeDeleted = false,
  }) async {
    final result = await getList(
      page: 1,
      perPage: 200,
      filter: filter,
      sort: sort,
      expand: expand,
      includeDeleted: includeDeleted,
    );
    return result.items;
  }

  /// Получение только логически удалённых записей (для корзины)
  Future<List<T>> getDeleted({String? sort, String? expand}) async {
    return getAll(
      filter: 'deletedAt != ""',
      sort: sort ?? '-deletedAt',
      expand: expand,
      includeDeleted: true,
    );
  }

  Future<T> getById(String id, {String? expand}) async {
    try {
      final query = <String, dynamic>{};
      final effectiveExpand = expand ?? defaultExpand;
      if (effectiveExpand != null && effectiveExpand.isNotEmpty) {
        query['expand'] = effectiveExpand;
      }

      final response = await dio.get<dynamic>(
        '$_recordsPath/$id',
        queryParameters: query.isEmpty ? null : query,
      );
      return fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiClient.mapDioError(e);
    }
  }

  Future<T> create(Map<String, dynamic> body, {String? expand}) async {
    try {
      final query = <String, dynamic>{};
      final effectiveExpand = expand ?? defaultExpand;
      if (effectiveExpand != null && effectiveExpand.isNotEmpty) {
        query['expand'] = effectiveExpand;
      }

      final response = await dio.post<dynamic>(
        _recordsPath,
        data: body,
        queryParameters: query.isEmpty ? null : query,
      );
      return fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiClient.mapDioError(e);
    }
  }

  Future<T> update(
    String id,
    Map<String, dynamic> body, {
    String? expand,
  }) async {
    try {
      final query = <String, dynamic>{};
      final effectiveExpand = expand ?? defaultExpand;
      if (effectiveExpand != null && effectiveExpand.isNotEmpty) {
        query['expand'] = effectiveExpand;
      }

      final response = await dio.patch<dynamic>(
        '$_recordsPath/$id',
        data: body,
        queryParameters: query.isEmpty ? null : query,
      );
      return fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiClient.mapDioError(e);
    }
  }

  /// Логическое удаление (перенос в корзину)
  Future<T> softDelete(String id) async {
    return update(id, {'deletedAt': DateTime.now().toUtc().toIso8601String()});
  }

  /// Восстановление из корзины
  Future<T> restore(String id) async {
    return update(id, {'deletedAt': null});
  }

  /// Физическое удаление из БД
  Future<void> hardDelete(String id) async {
    try {
      await dio.delete<dynamic>('$_recordsPath/$id');
    } on DioException catch (e) {
      throw ApiClient.mapDioError(e);
    }
  }

  /// Множественное логическое удаление
  Future<void> bulkSoftDelete(List<String> ids) async {
    for (final id in ids) {
      await softDelete(id);
    }
  }

  /// Множественное физическое удаление
  Future<void> bulkHardDelete(List<String> ids) async {
    for (final id in ids) {
      await hardDelete(id);
    }
  }
}
