import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../data/models/analysis_models.dart';
import '../cubit/analysis_cubit.dart';
import '../cubit/analysis_state.dart';

class AnalysisScreen extends StatelessWidget {
  const AnalysisScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AnalysisCubit>(
      create: (_) => sl<AnalysisCubit>()..fetchLatest(),
      child: const _AnalysisView(),
    );
  }
}

class _AnalysisView extends StatelessWidget {
  const _AnalysisView();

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
          'AI Career Analysis',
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
              final isBusy =
                  state is AnalysisLoading || state is AnalysisRefreshing;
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
                tooltip: 'Refresh Analysis',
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
            if (state is AnalysisLoading) {
              return const Center(
                child: CircularProgressIndicator(
                  valueColor:
                      AlwaysStoppedAnimation<Color>(AppColors.primaryLight),
                ),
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

            if (job == null) {
              return _buildEmptyView(context);
            }

            return RefreshIndicator(
              onRefresh: () => context.read<AnalysisCubit>().fetchLatest(),
              color: AppColors.primaryLight,
              backgroundColor: AppColors.surfaceCard,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildJobStatusCard(
                      context,
                      job,
                      isRefreshing: state is AnalysisRefreshing,
                    ),
                    if (job.isOutdated) ...[
                      const SizedBox(height: 14),
                      _buildOutdatedBanner(context),
                    ],
                    if (job.profileAnalysisResult != null) ...[
                      const SizedBox(height: 18),
                      _buildProfileSummaryCard(job.profileAnalysisResult!),
                      const SizedBox(height: 16),
                      _buildSkillsGroupCard(
                        title: 'Hard Skills',
                        skills: job.profileAnalysisResult!.hardSkills,
                      ),
                      if (job.profileAnalysisResult!.softSkills.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        _buildSkillsGroupCard(
                          title: 'Soft Skills',
                          skills: job.profileAnalysisResult!.softSkills,
                        ),
                      ],
                      if (job
                          .profileAnalysisResult!.otherSkills.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        _buildSkillsGroupCard(
                          title: 'Other Skills',
                          skills: job.profileAnalysisResult!.otherSkills,
                        ),
                      ],
                      if (job.profileAnalysisResult!.strengths.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        _buildBulletCard(
                          title: 'Strengths',
                          icon: Icons.check_circle_outline_rounded,
                          accentColor: AppColors.success,
                          items: job.profileAnalysisResult!.strengths,
                        ),
                      ],
                      if (job.profileAnalysisResult!.improvementAreas
                          .isNotEmpty) ...[
                        const SizedBox(height: 16),
                        _buildBulletCard(
                          title: 'Areas to Improve',
                          icon: Icons.trending_up_rounded,
                          accentColor: AppColors.warning,
                          items: job.profileAnalysisResult!.improvementAreas,
                        ),
                      ],
                    ] else ...[
                      const SizedBox(height: 20),
                      _buildPendingResultCard(context, job),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildJobStatusCard(
    BuildContext context,
    AnalysisJobStatusModel job, {
    required bool isRefreshing,
  }) {
    final statusLabel = job.status ?? 'Unknown';
    final stageLabel = job.currentStage ?? 'Ready';
    final statusColor = job.errorCode != null
        ? AppColors.error
        : job.isInProgress
            ? AppColors.warning
            : AppColors.success;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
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
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                ),
                child: Text(
                  statusLabel.toUpperCase(),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              if (job.track != null && job.track!.isNotEmpty)
                Text(
                  job.track!,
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
          Text(
            'Stage: $stageLabel',
            style: AppTextStyles.h3.copyWith(fontSize: 16),
          ),
          if (job.errorCode != null && job.errorCode!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Error code: ${job.errorCode}',
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                color: AppColors.error,
              ),
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: isRefreshing
                  ? null
                  : () => context.read<AnalysisCubit>().refreshAnalysis(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 42),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                elevation: 0,
              ),
              child: Text(
                isRefreshing ? 'Refreshing Analysis...' : 'Run / Refresh Analysis',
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

  Widget _buildOutdatedBanner(BuildContext context) {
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
              'Your profile was updated since the last analysis. Refresh to get updated AI insights.',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileSummaryCard(ProfileAnalysisResultModel result) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'AI PROFILE SUMMARY',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryLight,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 8),
          if (result.professionalIdentity.isNotEmpty) ...[
            Text(
              result.professionalIdentity,
              style: AppTextStyles.h3.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (result.profileSummary.isNotEmpty)
            Text(
              result.profileSummary,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 13.5,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
          if (result.totalExperienceMonths != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                'Verified Experience: ${result.totalExperienceMonths} months',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
          if (result.educationSummary.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text(
              'Education',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              result.educationSummary,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
          if (result.projectSummary.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text(
              'Projects',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              result.projectSummary,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSkillsGroupCard({
    required String title,
    required List<SkillAssessmentModel> skills,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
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
              Text(
                title,
                style: AppTextStyles.h3.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${skills.length}',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryLight,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (skills.isEmpty)
            const Text(
              'No skills detected in this category yet.',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            )
          else
            ...skills.map((skill) {
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            skill.normalizedSkill,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            skill.level,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryLight,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (skill.evidence.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        skill.evidence.first,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildBulletCard({
    required String title,
    required IconData icon,
    required Color accentColor,
    required List<String> items,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: accentColor, size: 18),
              const SizedBox(width: 8),
              Text(
                title,
                style: AppTextStyles.h3.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '• ',
                    style: TextStyle(
                      color: accentColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      item,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPendingResultCard(
    BuildContext context,
    AnalysisJobStatusModel job,
  ) {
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
          const Icon(
            Icons.auto_awesome_outlined,
            size: 36,
            color: AppColors.primaryLight,
          ),
          const SizedBox(height: 12),
          Text(
            job.isInProgress
                ? 'Analysis is currently running...'
                : 'No analysis results available yet.',
            textAlign: TextAlign.center,
            style: AppTextStyles.h3.copyWith(fontSize: 16),
          ),
          const SizedBox(height: 6),
          const Text(
            'Tap Run / Refresh Analysis above to analyze your profile and skills.',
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
              'No analysis found yet',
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
              child: const Text('Start AI Analysis'),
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
