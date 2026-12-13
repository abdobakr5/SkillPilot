import 'package:flutter_test/flutter_test.dart';
import 'package:skillpilot/features/analysis/data/models/analysis_models.dart';

void main() {
  group('Analysis Models Tests', () {
    test('SkillAssessmentModel parses snake_case and camelCase fields', () {
      final snake = SkillAssessmentModel.fromJson({
        'original_names': ['Flutter', 'Dart'],
        'normalized_skill': 'Flutter',
        'level': 'Advanced',
        'evidence': ['Built SkillPilot'],
        'source': ['GitHub'],
      });

      expect(snake.originalNames, ['Flutter', 'Dart']);
      expect(snake.normalizedSkill, 'Flutter');
      expect(snake.level, 'Advanced');
      expect(snake.evidence, ['Built SkillPilot']);
      expect(snake.source, ['GitHub']);

      final camel = SkillAssessmentModel.fromJson({
        'originalNames': ['NodeJS'],
        'normalizedSkill': 'Node.js',
      });

      expect(camel.originalNames, ['NodeJS']);
      expect(camel.normalizedSkill, 'Node.js');
      expect(camel.level, 'Unknown');
    });

    test('ProfileAnalysisResultModel unwraps nested profile_analysis object',
        () {
      final model = ProfileAnalysisResultModel.fromJson({
        'profile_analysis': {
          'professional_identity': 'Mobile Engineer',
          'profile_summary': 'Experienced Flutter developer',
          'total_experience_months': 24,
          'education_summary': 'CS BSc',
          'project_summary': '3 production apps',
          'hard_skills': [
            {'normalized_skill': 'Flutter', 'level': 'Advanced'}
          ],
          'soft_skills': [],
          'other_skills': [],
          'strengths': ['Clean architecture'],
          'improvement_areas': ['Testing'],
        }
      });

      expect(model.professionalIdentity, 'Mobile Engineer');
      expect(model.totalExperienceMonths, 24);
      expect(model.hardSkills.length, 1);
      expect(model.hardSkills.first.normalizedSkill, 'Flutter');
      expect(model.strengths, ['Clean architecture']);
      expect(model.improvementAreas, ['Testing']);
    });

    test('AnalysisJobStatusModel.isInProgress detects active statuses', () {
      for (final active in [
        'pending',
        'Queued',
        'RUNNING',
        'processing',
        'inProgress',
        'in_progress',
      ]) {
        final job = AnalysisJobStatusModel(
          jobId: '1',
          status: active,
          isOutdated: false,
          attemptCount: 1,
          maxAttempts: 3,
        );
        expect(job.isInProgress, true, reason: 'Expected $active to be active');
      }

      const completedJob = AnalysisJobStatusModel(
        jobId: '1',
        status: 'Completed',
        isOutdated: false,
        attemptCount: 1,
        maxAttempts: 3,
      );
      expect(completedJob.isInProgress, false);
    });

    test('AnalysisJobStatusModel.fromJson parses nested results and timestamps',
        () {
      final job = AnalysisJobStatusModel.fromJson({
        'jobId': 'job-99',
        'status': 'Completed',
        'currentStage': 'Done',
        'track': 'MobileAppDevelopment',
        'isOutdated': false,
        'attemptCount': 1,
        'maxAttempts': 3,
        'createdAt': '2026-12-13T10:00:00Z',
        'completedAt': '2026-12-13T10:01:00Z',
        'profileAnalysisResult': {
          'professionalIdentity': 'Flutter Dev',
          'profileSummary': 'Strong mobile skills',
        },
        'gapReadinessResult': {'score': 82},
      });

      expect(job.jobId, 'job-99');
      expect(job.status, 'Completed');
      expect(job.profileAnalysisResult?.professionalIdentity, 'Flutter Dev');
      expect(job.gapReadinessResult?['score'], 82);
      expect(job.createdAt, isNotNull);
      expect(job.completedAt, isNotNull);
    });
  });
}
