import 'package:equatable/equatable.dart';

class RepositoryLanguageModel extends Equatable {
  final String languageName;
  final int bytes;
  final double percentage;

  const RepositoryLanguageModel({
    required this.languageName,
    required this.bytes,
    required this.percentage,
  });

  factory RepositoryLanguageModel.fromJson(Map<String, dynamic> json) {
    return RepositoryLanguageModel(
      languageName: json['languageName']?.toString() ?? 'Code',
      bytes: (json['bytes'] as num?)?.toInt() ?? 0,
      percentage: (json['percentage'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'languageName': languageName,
      'bytes': bytes,
      'percentage': percentage,
    };
  }

  @override
  List<Object?> get props => [languageName, bytes, percentage];
}

class UserRepositoryModel extends Equatable {
  final String id;
  final int gitHubRepoId;
  final String name;
  final String fullName;
  final String? description;
  final String htmlUrl;
  final String? primaryLanguage;
  final int stargazersCount;
  final int forksCount;
  final int openIssuesCount;
  final bool isFork;
  final bool isFeatured;
  final DateTime? repoCreatedAt;
  final DateTime? repoUpdatedAt;
  final DateTime? pushedAt;
  final DateTime? lastSyncedAt;
  final List<RepositoryLanguageModel> languages;

  const UserRepositoryModel({
    required this.id,
    required this.gitHubRepoId,
    required this.name,
    required this.fullName,
    this.description,
    required this.htmlUrl,
    this.primaryLanguage,
    required this.stargazersCount,
    required this.forksCount,
    required this.openIssuesCount,
    required this.isFork,
    required this.isFeatured,
    this.repoCreatedAt,
    this.repoUpdatedAt,
    this.pushedAt,
    this.lastSyncedAt,
    this.languages = const [],
  });

  factory UserRepositoryModel.fromJson(Map<String, dynamic> json) {
    final rawLanguages = json['languages'];
    final List<RepositoryLanguageModel> languagesList = [];
    if (rawLanguages is List) {
      for (final item in rawLanguages) {
        if (item is Map) {
          languagesList.add(
            RepositoryLanguageModel.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    return UserRepositoryModel(
      id: json['id']?.toString() ?? '',
      gitHubRepoId: (json['gitHubRepoId'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? 'Untitled Repository',
      fullName: json['fullName']?.toString() ?? '',
      description: json['description']?.toString(),
      htmlUrl: json['htmlUrl']?.toString() ?? '',
      primaryLanguage: json['primaryLanguage']?.toString(),
      stargazersCount: (json['stargazersCount'] as num?)?.toInt() ?? 0,
      forksCount: (json['forksCount'] as num?)?.toInt() ?? 0,
      openIssuesCount: (json['openIssuesCount'] as num?)?.toInt() ?? 0,
      isFork: json['isFork'] as bool? ?? false,
      isFeatured: json['isFeatured'] as bool? ?? false,
      repoCreatedAt: json['repoCreatedAt'] != null
          ? DateTime.tryParse(json['repoCreatedAt'].toString())
          : null,
      repoUpdatedAt: json['repoUpdatedAt'] != null
          ? DateTime.tryParse(json['repoUpdatedAt'].toString())
          : null,
      pushedAt: json['pushedAt'] != null
          ? DateTime.tryParse(json['pushedAt'].toString())
          : null,
      lastSyncedAt: json['lastSyncedAt'] != null
          ? DateTime.tryParse(json['lastSyncedAt'].toString())
          : null,
      languages: languagesList,
    );
  }

  UserRepositoryModel copyWith({
    String? id,
    int? gitHubRepoId,
    String? name,
    String? fullName,
    String? description,
    String? htmlUrl,
    String? primaryLanguage,
    int? stargazersCount,
    int? forksCount,
    int? openIssuesCount,
    bool? isFork,
    bool? isFeatured,
    DateTime? repoCreatedAt,
    DateTime? repoUpdatedAt,
    DateTime? pushedAt,
    DateTime? lastSyncedAt,
    List<RepositoryLanguageModel>? languages,
  }) {
    return UserRepositoryModel(
      id: id ?? this.id,
      gitHubRepoId: gitHubRepoId ?? this.gitHubRepoId,
      name: name ?? this.name,
      fullName: fullName ?? this.fullName,
      description: description ?? this.description,
      htmlUrl: htmlUrl ?? this.htmlUrl,
      primaryLanguage: primaryLanguage ?? this.primaryLanguage,
      stargazersCount: stargazersCount ?? this.stargazersCount,
      forksCount: forksCount ?? this.forksCount,
      openIssuesCount: openIssuesCount ?? this.openIssuesCount,
      isFork: isFork ?? this.isFork,
      isFeatured: isFeatured ?? this.isFeatured,
      repoCreatedAt: repoCreatedAt ?? this.repoCreatedAt,
      repoUpdatedAt: repoUpdatedAt ?? this.repoUpdatedAt,
      pushedAt: pushedAt ?? this.pushedAt,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      languages: languages ?? this.languages,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'gitHubRepoId': gitHubRepoId,
      'name': name,
      'fullName': fullName,
      'description': description,
      'htmlUrl': htmlUrl,
      'primaryLanguage': primaryLanguage,
      'stargazersCount': stargazersCount,
      'forksCount': forksCount,
      'openIssuesCount': openIssuesCount,
      'isFork': isFork,
      'isFeatured': isFeatured,
      'repoCreatedAt': repoCreatedAt?.toIso8601String(),
      'repoUpdatedAt': repoUpdatedAt?.toIso8601String(),
      'pushedAt': pushedAt?.toIso8601String(),
      'lastSyncedAt': lastSyncedAt?.toIso8601String(),
      'languages': languages.map((l) => l.toJson()).toList(),
    };
  }

  @override
  List<Object?> get props => [
        id,
        gitHubRepoId,
        name,
        fullName,
        description,
        htmlUrl,
        primaryLanguage,
        stargazersCount,
        forksCount,
        openIssuesCount,
        isFork,
        isFeatured,
        repoCreatedAt,
        repoUpdatedAt,
        pushedAt,
        lastSyncedAt,
        languages,
      ];
}
