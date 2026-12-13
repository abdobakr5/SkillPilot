class SkillAssessmentModel {
  final List<String> originalNames;
  final String normalizedSkill;
  final String level;
  final List<String> evidence;
  final List<String> source;

  const SkillAssessmentModel({
    required this.originalNames,
    required this.normalizedSkill,
    required this.level,
    required this.evidence,
    required this.source,
  });

  factory SkillAssessmentModel.fromJson(Map<String, dynamic> json) {
    return SkillAssessmentModel(
      originalNames: _toStringList(
        json['original_names'] ?? json['originalNames'],
      ),
      normalizedSkill:
          (json['normalized_skill'] ?? json['normalizedSkill'] ?? '').toString(),
      level: (json['level'] ?? 'Unknown').toString(),
      evidence: _toStringList(json['evidence']),
      source: _toStringList(json['source']),
    );
  }
}

class ProfileAnalysisResultModel {
  final String professionalIdentity;
  final String profileSummary;
  final int? totalExperienceMonths;
  final String educationSummary;
  final String projectSummary;
  final List<SkillAssessmentModel> hardSkills;
  final List<SkillAssessmentModel> softSkills;
  final List<SkillAssessmentModel> otherSkills;
  final List<String> strengths;
  final List<String> improvementAreas;

  const ProfileAnalysisResultModel({
    required this.professionalIdentity,
    required this.profileSummary,
    this.totalExperienceMonths,
    required this.educationSummary,
    required this.projectSummary,
    required this.hardSkills,
    required this.softSkills,
    required this.otherSkills,
    required this.strengths,
    required this.improvementAreas,
  });

  factory ProfileAnalysisResultModel.fromJson(Map<String, dynamic> raw) {
    // Handle optional nesting under `profile_analysis` or `profileAnalysis`
    final json = (raw['profile_analysis'] is Map<String, dynamic>)
        ? raw['profile_analysis'] as Map<String, dynamic>
        : (raw['profileAnalysis'] is Map<String, dynamic>)
            ? raw['profileAnalysis'] as Map<String, dynamic>
            : raw;

    return ProfileAnalysisResultModel(
      professionalIdentity:
          (json['professional_identity'] ?? json['professionalIdentity'] ?? '')
              .toString(),
      profileSummary:
          (json['profile_summary'] ?? json['profileSummary'] ?? '').toString(),
      totalExperienceMonths: _toNullableInt(
        json['total_experience_months'] ?? json['totalExperienceMonths'],
      ),
      educationSummary:
          (json['education_summary'] ?? json['educationSummary'] ?? '')
              .toString(),
      projectSummary:
          (json['project_summary'] ?? json['projectSummary'] ?? '').toString(),
      hardSkills: _toSkillList(json['hard_skills'] ?? json['hardSkills']),
      softSkills: _toSkillList(json['soft_skills'] ?? json['softSkills']),
      otherSkills: _toSkillList(json['other_skills'] ?? json['otherSkills']),
      strengths: _toStringList(json['strengths']),
      improvementAreas: _toStringList(
        json['improvement_areas'] ?? json['improvementAreas'],
      ),
    );
  }
}

class AnalysisJobStatusModel {
  final String jobId;
  final String? status;
  final String? currentStage;
  final String? track;
  final String? searchScope;
  final String? profileVersion;
  final bool isOutdated;
  final String? marketSnapshotId;
  final String? errorCode;
  final int attemptCount;
  final int maxAttempts;
  final DateTime? nextRetryAt;
  final DateTime? createdAt;
  final DateTime? profileAnalysisCompletedAt;
  final DateTime? completedAt;
  final ProfileAnalysisResultModel? profileAnalysisResult;
  final Map<String, dynamic>? gapReadinessResult;
  final Map<String, dynamic>? rawJson;

  const AnalysisJobStatusModel({
    required this.jobId,
    this.status,
    this.currentStage,
    this.track,
    this.searchScope,
    this.profileVersion,
    required this.isOutdated,
    this.marketSnapshotId,
    this.errorCode,
    required this.attemptCount,
    required this.maxAttempts,
    this.nextRetryAt,
    this.createdAt,
    this.profileAnalysisCompletedAt,
    this.completedAt,
    this.profileAnalysisResult,
    this.gapReadinessResult,
    this.rawJson,
  });

  bool get isInProgress {
    final s = (status ?? '').toLowerCase();
    return s == 'pending' ||
        s == 'queued' ||
        s == 'running' ||
        s == 'processing' ||
        s == 'retrying' ||
        s == 'inprogress' ||
        s == 'in_progress';
  }

  factory AnalysisJobStatusModel.fromJson(Map<String, dynamic> json) {
    final rawProfile = json['profileAnalysisResult'];
    ProfileAnalysisResultModel? parsedProfile;
    if (rawProfile is Map<String, dynamic> && rawProfile.isNotEmpty) {
      parsedProfile = ProfileAnalysisResultModel.fromJson(rawProfile);
    }

    final rawGap = json['gapReadinessResult'];
    Map<String, dynamic>? parsedGap;
    if (rawGap is Map<String, dynamic> && rawGap.isNotEmpty) {
      parsedGap = rawGap;
    }

    return AnalysisJobStatusModel(
      jobId: (json['jobId'] ?? '').toString(),
      status: json['status']?.toString(),
      currentStage: json['currentStage']?.toString(),
      track: json['track']?.toString(),
      searchScope: json['searchScope']?.toString(),
      profileVersion: json['profileVersion']?.toString(),
      isOutdated: json['isOutdated'] == true,
      marketSnapshotId: json['marketSnapshotId']?.toString(),
      errorCode: json['errorCode']?.toString(),
      attemptCount: _toNullableInt(json['attemptCount']) ?? 0,
      maxAttempts: _toNullableInt(json['maxAttempts']) ?? 0,
      nextRetryAt: _toDateTime(json['nextRetryAt']),
      createdAt: _toDateTime(json['createdAt']),
      profileAnalysisCompletedAt:
          _toDateTime(json['profileAnalysisCompletedAt']),
      completedAt: _toDateTime(json['completedAt']),
      profileAnalysisResult: parsedProfile,
      gapReadinessResult: parsedGap,
      rawJson: json,
    );
  }
}

List<String> _toStringList(dynamic value) {
  if (value is List) {
    return value.map((e) => e.toString()).toList();
  }
  return const [];
}

List<SkillAssessmentModel> _toSkillList(dynamic value) {
  if (value is List) {
    return value
        .whereType<Map<String, dynamic>>()
        .map(SkillAssessmentModel.fromJson)
        .toList();
  }
  return const [];
}

int? _toNullableInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

DateTime? _toDateTime(dynamic value) {
  if (value is String && value.isNotEmpty) {
    return DateTime.tryParse(value);
  }
  return null;
}
