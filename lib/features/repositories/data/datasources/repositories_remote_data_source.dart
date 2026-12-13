import 'dart:convert';
import '../../../../core/network/api_consumer.dart';
import '../../../../core/network/end_points.dart';
import '../models/repository_model.dart';

abstract class RepositoriesRemoteDataSource {
  Future<List<UserRepositoryModel>> getRepositories();
  Future<List<UserRepositoryModel>> syncRepositories();
  Future<bool> toggleFeatured(String id);
}

class RepositoriesRemoteDataSourceImpl implements RepositoriesRemoteDataSource {
  final ApiConsumer apiConsumer;

  RepositoriesRemoteDataSourceImpl({required this.apiConsumer});

  @override
  Future<List<UserRepositoryModel>> getRepositories() async {
    final response = await apiConsumer.get(EndPoints.repositories);
    return _parseRepositories(response);
  }

  @override
  Future<List<UserRepositoryModel>> syncRepositories() async {
    final response = await apiConsumer.post(EndPoints.repositoriesSync);
    return _parseRepositories(response);
  }

  List<UserRepositoryModel> _parseRepositories(dynamic response) {
    dynamic payload = response;
    if (payload is String) {
      try {
        payload = jsonDecode(payload);
      } catch (_) {}
    }

    List<dynamic> list = [];
    if (payload is Map && payload.containsKey('data')) {
      final dynamic data = payload['data'];
      if (data is List) {
        list = data;
      }
    } else if (payload is List) {
      list = payload;
    }

    return list
        .whereType<Map>()
        .map((e) => UserRepositoryModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<bool> toggleFeatured(String id) async {
    final response = await apiConsumer.patch(EndPoints.repositoryFeatured(id));

    dynamic payload = response;
    if (payload is String) {
      try {
        payload = jsonDecode(payload);
      } catch (_) {}
    }

    if (payload is Map) {
      final dynamic data = payload['data'];
      if (data is bool) return data;
      final dynamic succeeded = payload['succeeded'];
      if (succeeded is bool) return succeeded;
    }
    return true;
  }
}

