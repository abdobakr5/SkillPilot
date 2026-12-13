import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_skeleton.dart';
import '../../data/models/analysis_models.dart';
import '../../data/models/gap_analysis_models.dart';
import '../cubit/analysis_cubit.dart';
import '../cubit/analysis_state.dart';

class AnalysisScreen extends StatefulWidget {
  const AnalysisScreen({super.key});

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  late final AnalysisCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = sl<AnalysisCubit>();
    if (_cubit.state is AnalysisInitial) {
      _cubit.initAndSyncInBackground();
    } else {
      _cubit.fetchLatest(silent: true, triggerIfOutdated: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AnalysisCubit>.value(
      value: _cubit,
      child: const _GapAnalysisView(),
    );
  }
}

class _GapAnalysisView extends StatelessWidget {
  const _GapAnalysisView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppColors.textPrimary,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Gap Analysis',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        actions: [
          BlocBuilder<AnalysisCubit, AnalysisState>(
            builder: (context, state) {
              final job = state is AnalysisLoaded
                  ? state.job
                  : state is AnalysisRefreshing
                      ? state.previousJob
                      : null;
              final isBusy = state is AnalysisLoading ||
                  state is AnalysisRefreshing ||
                  (job?.isInProgress ?? false);

              return IconButton(
                icon: isBusy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            AppColors.primaryLight,
                          ),
                        ),
                      )
                    : const Icon(
                        Icons.refresh_rounded,
                        color: AppColors.primaryLight,
                      ),
                tooltip: isBusy ? 'Analysis in progress' : 'Re-analyze Profile & Gaps',
                onPressed: isBusy
                    ? null
                    : () => context.read<AnalysisCubit>().refreshAnalysis(),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: BlocBuilder<AnalysisCubit, AnalysisState>(
          builder: (context, state) {
            if (state is AnalysisLoading || state is AnalysisInitial) {
              return const AppAnalysisSkeleton(
                statusTitle: 'Loading your gap analysis...',
                statusSubtitle: 'Fetching latest results from server.',
              );
            }

            if (state is AnalysisError) {
              return _buildErrorView(context, state.message);
            }

            final job = state is AnalysisLoaded
                ? state.job
                : state is AnalysisRefreshing
                    ? state.previousJob
                    : null;

            final gapAnalysis = state is AnalysisLoaded
                ? state.gapAnalysis
                : state is AnalysisRefreshing
                    ? state.previousGaps
                    : null;

            final selectedPriority = state is AnalysisLoaded
                ? state.selectedPriority
                : state is AnalysisRefreshing
                    ? state.selectedPriority
                    : null;

            final selectedGapType = state is AnalysisLoaded
                ? state.selectedGapType
                : state is AnalysisRefreshing
                    ? state.selectedGapType
                    : null;

            final isRefreshing = state is AnalysisRefreshing;

            if (job == null) {
              return _buildEmptyView(context);
            }

            return _GapAnalysisBody(
              job: job,
              gapAnalysis: gapAnalysis,
              selectedPriority: selectedPriority,
              selectedGapType: selectedGapType,
              isRefreshing: isRefreshing,
            );
          },
        ),
      ),
    );
  }

  Widget _buildEmptyView(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.analytics_outlined,
              size: 48,
              color: AppColors.primaryLight,
            ),
            const SizedBox(height: 12),
            const Text(
              'No gap analysis found yet',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () =>
                  context.read<AnalysisCubit>().refreshAnalysis(),
              child: const Text('Start Gap Analysis'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorView(BuildContext context, String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 40,
                color: AppColors.error,
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  OutlinedButton(
                    onPressed: () =>
                        context.read<AnalysisCubit>().fetchLatest(),
                    child: const Text('Retry'),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: () =>
                        context.read<AnalysisCubit>().refreshAnalysis(),
                    child: const Text('Run Analysis'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GapAnalysisBody extends StatelessWidget {
  final AnalysisJobStatusModel job;
  final GapAnalysisResponseModel? gapAnalysis;
  final String? selectedPriority;
  final String? selectedGapType;
  final bool isRefreshing;

  const _GapAnalysisBody({
    required this.job,
    required this.gapAnalysis,
    required this.selectedPriority,
    required this.selectedGapType,
    required this.isRefreshing,
  });

  @override
  Widget build(BuildContext context) {
    final isRunning = isRefreshing || job.isInProgress;
    final report = gapAnalysis?.report;

    if (isRunning && (report == null || !(gapAnalysis?.isReady ?? false))) {
      final isGapStage =
          (job.currentStage ?? '').toLowerCase().contains('gap');
      return AppAnalysisSkeleton(
        statusTitle: isGapStage
            ? 'Almost there! Matching skills with the market...'
            : 'Here we go! Analyzing your profile...',
        statusSubtitle:
            'Your gap report will appear automatically as soon as it is ready.',
      );
    }

    // Client-side filtering (0 API calls)
    final filteredGaps = report?.prioritizedGaps.where((gap) {
          if (selectedPriority != null &&
              gap.priority.toLowerCase() != selectedPriority!.toLowerCase()) {
            return false;
          }
          if (selectedGapType != null &&
              gap.gapType.toLowerCase() != selectedGapType!.toLowerCase()) {
            return false;
          }
          return true;
        }).toList() ??
        const <PrioritizedGapModel>[];

    return RefreshIndicator(
      onRefresh: () => context.read<AnalysisCubit>().fetchLatest(silent: true),
      color: AppColors.primaryLight,
      backgroundColor: AppColors.surfaceCard,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeaderCard(context, isRunning: isRunning),
            if (job.isOutdated) ...[
              const SizedBox(height: 12),
              _buildOutdatedBanner(context, isRunning: isRunning),
            ],
            const SizedBox(height: 16),
            if (report == null)
              _buildPendingGapsCard(isRunning: isRunning)
            else ...[
              _buildSummaryGrid(report.summary),
              const SizedBox(height: 16),
              _buildFilterRow(context),
              const SizedBox(height: 16),
              Text(
                'PRIORITIZED GAPS (${filteredGaps.length})',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 10),
              if (filteredGaps.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceCard,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Text(
                    'No gaps match the selected filter.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                )
              else
                ...filteredGaps.map(_buildGapCard),
              if (report.strengths.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text(
                  'MATCHED STRENGTHS (${report.strengths.length})',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 10),
                ...report.strengths.map(_buildStrengthCard),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCard(BuildContext context, {required bool isRunning}) {
    final statusText = gapAnalysis?.status ?? job.status ?? 'Not Started';
    final isReady = gapAnalysis?.isReady == true;
    final isFailed = statusText.toLowerCase() == 'failed';
    final badgeColor = isFailed
        ? AppColors.error
        : isReady
            ? AppColors.success
            : AppColors.warning;

    final canRefreshGapsOnly =
        job.profileAnalysisResult != null && !job.isOutdated;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: badgeColor.withValues(alpha: 0.4)),
                ),
                child: Text(
                  statusText.toUpperCase(),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: badgeColor,
                  ),
                ),
              ),
              if (gapAnalysis?.track != null &&
                  gapAnalysis!.track!.isNotEmpty)
                Text(
                  gapAnalysis!.track!,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryLight,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: isRunning
                  ? null
                  : () {
                      final cubit = context.read<AnalysisCubit>();
                      if (canRefreshGapsOnly) {
                        cubit.refreshGaps();
                      } else {
                        cubit.refreshAnalysis();
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.surfaceElevated,
                disabledForegroundColor: AppColors.textMuted,
                minimumSize: const Size(0, 42),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                elevation: 0,
              ),
              child: Text(
                isRunning
                    ? 'Analysis in Progress...'
                    : canRefreshGapsOnly
                        ? 'Re-run Gap Analysis'
                        : 'Re-analyze Profile & Gaps',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOutdatedBanner(BuildContext context, {required bool isRunning}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AppColors.warning,
            size: 20,
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Your CV or profile skills were updated. Re-analyze to update your gaps.',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          if (!isRunning)
            TextButton(
              onPressed: () =>
                  context.read<AnalysisCubit>().refreshAnalysis(),
              child: const Text(
                'Update',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.warning,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSummaryGrid(GapAnalysisSummaryModel summary) {
    return Row(
      children: [
        Expanded(
          child: _buildStatTile(
            label: 'Total Gaps',
            value: '${summary.totalGaps}',
            color: AppColors.primaryLight,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildStatTile(
            label: 'High',
            value: '${summary.byPriority.high}',
            color: AppColors.error,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildStatTile(
            label: 'Medium',
            value: '${summary.byPriority.medium}',
            color: AppColors.warning,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildStatTile(
            label: 'Strengths',
            value: '${summary.strengthsCount}',
            color: AppColors.success,
          ),
        ),
      ],
    );
  }

  Widget _buildStatTile({
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 10.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterRow(BuildContext context) {
    final cubit = context.read<AnalysisCubit>();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildFilterChip(
            label: 'All',
            selected: selectedPriority == null && selectedGapType == null,
            onTap: () => cubit.applyGapFilter(),
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: 'High',
            selected: selectedPriority == 'High',
            onTap: () => cubit.applyGapFilter(
              priority: selectedPriority == 'High' ? null : 'High',
              gapType: selectedGapType,
            ),
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: 'Medium',
            selected: selectedPriority == 'Medium',
            onTap: () => cubit.applyGapFilter(
              priority: selectedPriority == 'Medium' ? null : 'Medium',
              gapType: selectedGapType,
            ),
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: 'Low',
            selected: selectedPriority == 'Low',
            onTap: () => cubit.applyGapFilter(
              priority: selectedPriority == 'Low' ? null : 'Low',
              gapType: selectedGapType,
            ),
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: 'Missing',
            selected: selectedGapType == 'missing',
            onTap: () => cubit.applyGapFilter(
              priority: selectedPriority,
              gapType: selectedGapType == 'missing' ? null : 'missing',
            ),
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: 'Level Gap',
            selected: selectedGapType == 'level_gap',
            onTap: () => cubit.applyGapFilter(
              priority: selectedPriority,
              gapType: selectedGapType == 'level_gap' ? null : 'level_gap',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildGapCard(PrioritizedGapModel gap) {
    final pLower = gap.priority.toLowerCase();
    final priorityColor = pLower == 'high'
        ? AppColors.error
        : pLower == 'medium'
            ? AppColors.warning
            : AppColors.primaryLight;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  gap.skill,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: priorityColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  gap.priority,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: priorityColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _miniTag(gap.gapType.replaceAll('_', ' ')),
              if (gap.levelComparison.isNotEmpty) _miniTag(gap.levelComparison),
              if (gap.importance.isNotEmpty) _miniTag(gap.importance),
            ],
          ),
          if (gap.reason != null && gap.reason!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              gap.reason!,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
          if (gap.fulfillmentScore != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: gap.fulfillmentScore!.clamp(0.0, 1.0),
                minHeight: 5,
                backgroundColor: AppColors.surfaceElevated,
                valueColor: AlwaysStoppedAnimation<Color>(priorityColor),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStrengthCard(StrengthSkillModel s) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.check_circle_outline_rounded,
            color: AppColors.success,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.skill,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (s.matchedVia != null && s.matchedVia!.isNotEmpty)
                  Text(
                    'Matched via ${s.matchedVia} (${s.relation ?? 'same'})',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          if (s.requiredLevel != null && s.requiredLevel!.isNotEmpty)
            _miniTag(s.requiredLevel!),
        ],
      ),
    );
  }

  Widget _miniTag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }

  Widget _buildPendingGapsCard({required bool isRunning}) {
    final isFailed = (job.status ?? '').toLowerCase() == 'failed';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(
            isFailed ? Icons.error_outline_rounded : Icons.analytics_outlined,
            size: 36,
            color: isFailed ? AppColors.error : AppColors.primaryLight,
          ),
          const SizedBox(height: 12),
          Text(
            isFailed
                ? 'Previous analysis failed (${job.errorCode ?? 'Error'}).'
                : isRunning
                    ? 'Gap Analysis is running...'
                    : 'Gap Analysis report is not ready yet.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Tap the button above to run your profile & gap analysis.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
