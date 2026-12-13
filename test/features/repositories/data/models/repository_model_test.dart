import 'package:flutter_test/flutter_test.dart';
import 'package:skillpilot/features/repositories/data/models/repository_model.dart';

void main() {
  group('UserRepositoryModel Tests', () {
    test('UserRepositoryModel deserializes correctly from backend JSON', () {
      final json = {
        'id': 'd290f1ee-6c54-4b01-90e6-d701748f0851',
        'gitHubRepoId': 84729103,
        'name': 'skillpilot-core',
        'fullName': 'alexchen/skillpilot-core',
        'description': 'Real-time engineering telemetry and AI roadmap sync.',
        'htmlUrl': 'https://github.com/alexchen/skillpilot-core',
        'primaryLanguage': 'Dart',
        'stargazersCount': 42,
        'forksCount': 8,
        'openIssuesCount': 3,
        'isFork': false,
        'isFeatured': true,
        'repoCreatedAt': '2026-01-10T12:00:00Z',
        'repoUpdatedAt': '2026-10-15T18:30:00Z',
        'pushedAt': '2026-10-16T20:00:00Z',
        'lastSyncedAt': '2026-10-17T02:00:00Z',
        'languages': [
          {
            'languageName': 'Dart',
            'bytes': 150000,
            'percentage': 85.5,
          },
          {
            'languageName': 'C++',
            'bytes': 25000,
            'percentage': 14.5,
          },
        ],
      };

      final repo = UserRepositoryModel.fromJson(json);

      expect(repo.id, 'd290f1ee-6c54-4b01-90e6-d701748f0851');
      expect(repo.gitHubRepoId, 84729103);
      expect(repo.name, 'skillpilot-core');
      expect(repo.fullName, 'alexchen/skillpilot-core');
      expect(repo.primaryLanguage, 'Dart');
      expect(repo.stargazersCount, 42);
      expect(repo.forksCount, 8);
      expect(repo.isFeatured, true);
      expect(repo.languages.length, 2);
      expect(repo.languages.first.languageName, 'Dart');
      expect(repo.languages.first.percentage, 85.5);
    });

    test('copyWith updates isFeatured state without mutating other fields', () {
      const repo = UserRepositoryModel(
        id: 'repo-123',
        gitHubRepoId: 100,
        name: 'flutter-client',
        fullName: 'user/flutter-client',
        htmlUrl: 'https://github.com/user/flutter-client',
        stargazersCount: 15,
        forksCount: 3,
        openIssuesCount: 0,
        isFork: false,
        isFeatured: false,
      );

      final toggled = repo.copyWith(isFeatured: true);
      expect(toggled.isFeatured, true);
      expect(toggled.name, 'flutter-client');
      expect(toggled.id, 'repo-123');
    });

    test('toJson serializes UserRepositoryModel correctly', () {
      final repo = UserRepositoryModel(
        id: 'repo-456',
        gitHubRepoId: 200,
        name: 'backend-api',
        fullName: 'user/backend-api',
        htmlUrl: 'https://github.com/user/backend-api',
        primaryLanguage: 'C#',
        stargazersCount: 50,
        forksCount: 10,
        openIssuesCount: 2,
        isFork: false,
        isFeatured: true,
        languages: const [
          RepositoryLanguageModel(
            languageName: 'C#',
            bytes: 80000,
            percentage: 100.0,
          ),
        ],
      );

      final json = repo.toJson();
      expect(json['id'], 'repo-456');
      expect(json['name'], 'backend-api');
      expect(json['primaryLanguage'], 'C#');
      expect(json['isFeatured'], true);
      expect((json['languages'] as List).length, 1);
    });
  });
}
