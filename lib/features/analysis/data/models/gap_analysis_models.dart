class GapPriorityCountsModel {
  final int high;
  final int medium;
  final int low;

  const GapPriorityCountsModel({
    required this.high,
    required this.medium,
    required this.low,
  });

  factory GapPriorityCountsModel.fromJson(Map<String, dynamic> json) {
    return GapPriorityCountsModel(
      high: _asInt(json['high']),
      medium: _asInt(json['medium']),
      low: _asInt(json['low']),
    );
  }
}

class GapTypeCountsModel {
  final int missing;
  final int levelGap;

  const GapTypeCountsModel({
    required this.missing,
    required this.levelGap,
  });

  factory GapTypeCountsModel.fromJson(Map<String, dynamic> json) {
    return GapTypeCountsModel(
      missing: _asInt(json['missing']),
      levelGap: _asInt(json['levelGap']),
    );
  }
}

class GapAnalysisSummaryModel {
  final int totalGaps;
  final GapPriorityCountsModel byPriority;
  final GapTypeCountsModel byType;
  final int strengthsCount;
  final int importanceUnknown;

  const GapAnalysisSummaryModel({
    required this.totalGaps,
    required this.byPriority,
    required this.byType,
    required this.strengthsCount,
    required this.importanceUnknown,
  });

  factory GapAnalysisSummaryModel.fromJson(Map<String, dynamic> json) {
    return GapAnalysisSummaryModel(
      totalGaps: _asInt(json['totalGaps']),
      byPriority: GapPriorityCountsModel.fromJson(
        (json['byPriority'] as Map<String, dynamic>?) ?? const {},
      ),
      byType: GapTypeCountsModel.fromJson(
        (json['byType'] as Map<String, dynamic>?) ?? const {},
      ),
      strengthsCount: _asInt(json['strengthsCount']),
      importanceUnknown: _asInt(json['importanceUnknown']),
    );
  }
}

class PrioritizedGapModel {
  final String skill;
  final String gapType;
  final String priority;
  final String importance;
  final String? targetLevel;
  final String? currentLevel;
  final String levelComparison;
  final int? gapSteps;
  final double? marketWeight;
  final double? fulfillmentScore;
  final double? urgency;
  final String? reasonCode;
  final String? reason;
  final String? matchedVia;
  final String? relation;
  final List<String> flags;
  final int order;

  const PrioritizedGapModel({
    required this.skill,
    required this.gapType,
    required this.priority,
    required this.importance,
    this.targetLevel,
    this.currentLevel,
    required this.levelComparison,
    this.gapSteps,
    this.marketWeight,
    this.fulfillmentScore,
    this.urgency,
    this.reasonCode,
    this.reason,
    this.matchedVia,
    this.relation,
    required this.flags,
    required this.order,
  });

  factory PrioritizedGapModel.fromJson(Map<String, dynamic> json) {
    return PrioritizedGapModel(
      skill: (json['skill'] ?? '').toString(),
      gapType: (json['gapType'] ?? '').toString(),
      priority: (json['priority'] ?? '').toString(),
      importance: (json['importance'] ?? '').toString(),
      targetLevel: json['targetLevel']?.toString(),
      currentLevel: json['currentLevel']?.toString(),
      levelComparison: (json['levelComparison'] ?? '').toString(),
      gapSteps: _asNullableInt(json['gapSteps']),
      marketWeight: _asNullableDouble(json['marketWeight']),
      fulfillmentScore: _asNullableDouble(json['fulfillmentScore']),
      urgency: _asNullableDouble(json['urgency']),
      reasonCode: json['reasonCode']?.toString(),
      reason: json['reason']?.toString(),
      matchedVia: json['matchedVia']?.toString(),
      relation: json['relation']?.toString(),
      flags: (json['flags'] is List)
          ? (json['flags'] as List).map((e) => e.toString()).toList()
          : const [],
      order: _asInt(json['order']),
    );
  }
}

class StrengthSkillModel {
  final String skill;
  final String? requiredLevel;
  final String? matchedVia;
  final String? relation;
  final bool needsVerification;
  final String? importance;
  final double? marketWeight;

  const StrengthSkillModel({
    required this.skill,
    this.requiredLevel,
    this.matchedVia,
    this.relation,
    required this.needsVerification,
    this.importance,
    this.marketWeight,
  });

  factory StrengthSkillModel.fromJson(Map<String, dynamic> json) {
    return StrengthSkillModel(
      skill: (json['skill'] ?? '').toString(),
      requiredLevel: json['requiredLevel']?.toString(),
      matchedVia: json['matchedVia']?.toString(),
      relation: json['relation']?.toString(),
      needsVerification: json['needsVerification'] == true,
      importance: json['importance']?.toString(),
      marketWeight: _asNullableDouble(json['marketWeight']),
    );
  }
}

class GapAnalysisReportModel {
  final GapAnalysisSummaryModel summary;
  final List<PrioritizedGapModel> prioritizedGaps;
  final List<StrengthSkillModel> strengths;

  const GapAnalysisReportModel({
    required this.summary,
    required this.prioritizedGaps,
    required this.strengths,
  });

  factory GapAnalysisReportModel.fromJson(Map<String, dynamic> json) {
    final rawGaps = json['prioritizedGaps'];
    final rawStrengths = json['strengths'];

    return GapAnalysisReportModel(
      summary: GapAnalysisSummaryModel.fromJson(
        (json['summary'] as Map<String, dynamic>?) ?? const {},
      ),
      prioritizedGaps: (rawGaps is List)
          ? rawGaps
              .whereType<Map<String, dynamic>>()
              .map(PrioritizedGapModel.fromJson)
              .toList()
          : const [],
      strengths: (rawStrengths is List)
          ? rawStrengths
              .whereType<Map<String, dynamic>>()
              .map(StrengthSkillModel.fromJson)
              .toList()
          : const [],
    );
  }
}

class GapAnalysisResponseModel {
  final String jobId;
  final String? status;
  final String? currentStage;
  final String? track;
  final bool isOutdated;
  final bool isReady;
  final String? errorCode;
  final GapAnalysisReportModel? report;
  final Map<String, dynamic>? rawJson;

  const GapAnalysisResponseModel({
    required this.jobId,
    this.status,
    this.currentStage,
    this.track,
    required this.isOutdated,
    required this.isReady,
    this.errorCode,
    this.report,
    this.rawJson,
  });

  factory GapAnalysisResponseModel.fromJson(Map<String, dynamic> json) {
    final rawReport = json['report'];
    return GapAnalysisResponseModel(
      jobId: (json['jobId'] ?? '').toString(),
      status: json['status']?.toString(),
      currentStage: json['currentStage']?.toString(),
      track: json['track']?.toString(),
      isOutdated: json['isOutdated'] == true,
      isReady: json['isReady'] == true,
      errorCode: json['errorCode']?.toString(),
      report: (rawReport is Map<String, dynamic>)
          ? GapAnalysisReportModel.fromJson(rawReport)
          : null,
      rawJson: json,
    );
  }
}

int _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

int? _asNullableInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

double? _asNullableDouble(dynamic value) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}
