import 'package:equatable/equatable.dart';
import '../../data/models/analysis_models.dart';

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

  const AnalysisRefreshing({this.previousJob});

  @override
  List<Object?> get props => [previousJob?.jobId, previousJob?.status];
}

class AnalysisLoaded extends AnalysisState {
  final AnalysisJobStatusModel job;

  const AnalysisLoaded({required this.job});

  @override
  List<Object?> get props => [
        job.jobId,
        job.status,
        job.currentStage,
        job.isOutdated,
        job.completedAt,
      ];
}

class AnalysisError extends AnalysisState {
  final String message;

  const AnalysisError({required this.message});

  @override
  List<Object?> get props => [message];
}
