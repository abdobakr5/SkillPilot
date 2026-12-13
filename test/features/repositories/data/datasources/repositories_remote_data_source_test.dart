import 'package:flutter_test/flutter_test.dart';
import 'package:skillpilot/core/network/api_consumer.dart';
import 'package:skillpilot/core/network/end_points.dart';
import 'package:skillpilot/features/repositories/data/datasources/repositories_remote_data_source.dart';

class FakeApiConsumer extends Fake implements ApiConsumer {
  String? lastPath;
  dynamic nextResponse;

  @override
  Future<dynamic> get(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
  }) async {
    lastPath = path;
    return nextResponse;
  }

  @override
  Future<dynamic> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    bool isFormData = false,
  }) async {
    lastPath = path;
    return nextResponse;
  }

  @override
  Future<dynamic> patch(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    bool isFormData = false,
  }) async {
    lastPath = path;
    return nextResponse;
  }
}

void main() {
  late RepositoriesRemoteDataSourceImpl dataSource;
  late FakeApiConsumer fakeApiConsumer;

  final repoJson = {
    'id': 'repo-1',
    'name': 'skillpilot',
    'description': 'AI career copilot',
    'language': 'Dart',
    'starsCount': 12,
    'isFeatured': true,
  };

  setUp(() {
    fakeApiConsumer = FakeApiConsumer();
    dataSource = RepositoriesRemoteDataSourceImpl(apiConsumer: fakeApiConsumer);
  });

  group('RepositoriesRemoteDataSourceImpl Tests', () {
    test('getRepositories parses envelope Map with data list', () async {
      fakeApiConsumer.nextResponse = {'data': [repoJson]};

      final repos = await dataSource.getRepositories();

      expect(fakeApiConsumer.lastPath, EndPoints.repositories);
      expect(repos.length, 1);
      expect(repos.first.id, 'repo-1');
      expect(repos.first.name, 'skillpilot');
      expect(repos.first.isFeatured, true);
    });

    test('getRepositories parses raw JSON string list', () async {
      fakeApiConsumer.nextResponse =
          '[{"id":"repo-2","name":"backend","starsCount":5,"isFeatured":false}]';

      final repos = await dataSource.getRepositories();

      expect(repos.length, 1);
      expect(repos.first.id, 'repo-2');
      expect(repos.first.isFeatured, false);
    });

    test('syncRepositories posts to repositoriesSync and parses response',
        () async {
      fakeApiConsumer.nextResponse = [repoJson];

      final repos = await dataSource.syncRepositories();

      expect(fakeApiConsumer.lastPath, EndPoints.repositoriesSync);
      expect(repos.length, 1);
    });

    test('toggleFeatured returns bool from data field', () async {
      fakeApiConsumer.nextResponse = {'data': false};

      final result = await dataSource.toggleFeatured('repo-1');

      expect(fakeApiConsumer.lastPath, EndPoints.repositoryFeatured('repo-1'));
      expect(result, false);
    });
  });
}
