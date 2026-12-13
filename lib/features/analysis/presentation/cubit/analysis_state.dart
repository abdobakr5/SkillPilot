import 'package:equatable/equatable.dart';
import '../../data/models/analysis_models.dart';
import '../../data/models/gap_analysis_models.dart';

abstract class AnalysisState extends Equatable {
  const AnalysisState();

  @override
  List<Object?> get props => [];
}

class AnalysisInitial extends AnalysisState {
  const AnalysisInitial();
}

class AnalysisLoading extends AnalysisState {
  const AnalysisLoading();
}

class AnalysisRefreshing extends AnalysisState {
  final AnalysisJobStatusModel? previousJob;
  final GapAnalysisResponseModel? previousGaps;
  final String? selectedPriority;
  final String? selectedGapType;

  const AnalysisRefreshing({
    this.previousJob,
    this.previousGaps,
    this.selectedPriority,
    this.selectedGapType,
  });

  @override
  List<Object?> get props => [
        previousJob?.jobId,
        previousGaps?.jobId,
        selectedPriority,
        selectedGapType,
      ];
}

class AnalysisLoaded extends AnalysisState {
  final AnalysisJobStatusModel job;
  final GapAnalysisResponseModel? gapAnalysis;
  final String? selectedPriority;
  final String? selectedGapType;

  const AnalysisLoaded({
    required this.job,
    this.gapAnalysis,
    this.selectedPriority,
    this.selectedGapType,
  });

  @override
  List<Object?> get props => [
        job.jobId,
        job.status,
        job.currentStage,
        job.isOutdated,
        job.completedAt,
        gapAnalysis?.jobId,
        gapAnalysis?.isReady,
        gapAnalysis?.report?.prioritizedGaps.length,
        selectedPriority,
        selectedGapType,
      ];
}

class AnalysisError extends AnalysisState {
  final String message;

  const AnalysisError({required this.message});

  @override
  List<Object?> get props => [message];
}
