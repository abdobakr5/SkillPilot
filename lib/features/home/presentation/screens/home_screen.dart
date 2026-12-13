import 'package:flutter/material.dart';
import '../../../../core/databases/cache_helper.dart';
import '../../../../core/databases/secure_storage_helper.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/app_strings.dart';
import '../../../../core/widgets/app_status_dialog.dart';
import '../../../../core/widgets/skill_pilot_logo.dart';
import '../../../analysis/presentation/cubit/analysis_cubit.dart';
import '../../../setup/data/datasources/profile_remote_data_source.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _cacheKeyUserName = 'home_cached_user_name';
  static const _cacheKeyTrackName = 'home_cached_track_name';
  static const _cacheKeyProgress = 'home_cached_progress';
  static const _cacheKeyOnboardingDone = 'home_cached_onboarding_done';

  String _userName = 'Developer';
  String _trackName = AppStrings.homeTrackName;
  int _progressPercentage = 100;
  bool _isOnboardingCompleted = true;
  bool _isLoadingInitial = false;

  @override
  void initState() {
    super.initState();
    _hydrateFromCache();
    _loadUserAndStatus();
    sl<AnalysisCubit>().initAndSyncInBackground();
  }

  void _hydrateFromCache() {
    final cachedName = CacheHelper.getString(key: _cacheKeyUserName);
    final cachedTrack = CacheHelper.getString(key: _cacheKeyTrackName);
    final cachedProgress = CacheHelper.getInt(key: _cacheKeyProgress);
    final cachedDone = CacheHelper.getBool(key: _cacheKeyOnboardingDone);

    if (cachedName != null && cachedName.isNotEmpty) {
      _userName = cachedName;
    }
    if (cachedTrack != null && cachedTrack.isNotEmpty) {
      _trackName = cachedTrack;
    }
    if (cachedProgress != null) {
      _progressPercentage = cachedProgress;
    }
    if (cachedDone != null) {
      _isOnboardingCompleted = cachedDone;
    }

    _isLoadingInitial = cachedName == null || cachedTrack == null;
  }

  Future<void> _loadUserAndStatus() async {
    try {
      final ds = sl<ProfileRemoteDataSource>();

      // Fetch onboarding status & profile in parallel to halve load latency
      final results = await Future.wait([
        ds.getOnboardingStatus(),
        ds.getProfile().then<dynamic>((p) => p).catchError((_) => null),
      ]);

      final status = results[0];
      final profile = results[1];

      String? fetchedName;
      final fullName = profile?.basicInfo?.fullName as String?;
      if (fullName != null && fullName.trim().isNotEmpty) {
        fetchedName = fullName.trim().split(' ').first;
      }

      final nextTrack = (status.selectedTrackName != null &&
              status.selectedTrackName!.trim().isNotEmpty)
          ? status.selectedTrackName!
          : _trackName;

      final step = status.currentStep ?? 0;
      final int nextProgress;
      if (status.isOnboardingCompleted || step >= 4) {
        nextProgress = 100;
      } else if (step == 3 ||
          (status.hasAcceptedTerms && status.selectedTrack != null)) {
        nextProgress = 66;
      } else if (step == 2 || status.hasAcceptedTerms) {
        nextProgress = 33;
      } else {
        nextProgress = 0;
      }

      // Persist for instant hydration on next launch
      await Future.wait([
        if (fetchedName != null)
          CacheHelper.saveData(key: _cacheKeyUserName, value: fetchedName),
        CacheHelper.saveData(key: _cacheKeyTrackName, value: nextTrack),
        CacheHelper.saveData(key: _cacheKeyProgress, value: nextProgress),
        CacheHelper.saveData(
          key: _cacheKeyOnboardingDone,
          value: status.isOnboardingCompleted,
        ),
      ]);

      if (!mounted) return;
      setState(() {
        if (fetchedName != null) _userName = fetchedName;
        _trackName = nextTrack;
        _isOnboardingCompleted = status.isOnboardingCompleted;
        _progressPercentage = nextProgress;
        _isLoadingInitial = false;
      });
    } catch (_) {
      if (mounted && _isLoadingInitial) {
        setState(() => _isLoadingInitial = false);
      }
    }
  }

  void _onSignOut(BuildContext context) async {
    await sl<AnalysisCubit>().reset();
    await sl<SecureStorageHelper>().clearTokens();
    await Future.wait([
      CacheHelper.removeData(key: _cacheKeyUserName),
      CacheHelper.removeData(key: _cacheKeyTrackName),
      CacheHelper.removeData(key: _cacheKeyProgress),
      CacheHelper.removeData(key: _cacheKeyOnboardingDone),
    ]);
    if (!context.mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.auth,
      (route) => false,
    );
  }

  void _showFeatureDialog(
    BuildContext context, {
    required String title,
    required String description,
  }) {
    AppStatusDialog.show(
      context: context,
      title: title,
      message: description,
      buttonText: 'Got It',
      type: StatusDialogType.info,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: _buildNavigationDrawer(context),
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(
              Icons.menu_rounded,
              color: AppColors.textPrimary,
              size: 24,
            ),
            tooltip: 'Navigation Menu',
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        title: const SkillPilotLogo.compact(),
        actions: [
          GestureDetector(
            onTap: () => Navigator.of(context).pushNamed(AppRoutes.profile),
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 8),
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primaryLight, width: 1.5),
              ),
              child: CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.surfaceElevated,
                child: Text(
                  _userName.isNotEmpty ? _userName[0].toUpperCase() : 'S',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryLight,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadUserAndStatus,
          color: AppColors.primaryLight,
          backgroundColor: AppColors.surfaceCard,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildWelcomeProgressCard(context),
                const SizedBox(height: 20),
                _buildActiveTrackCard(context),
                const SizedBox(height: 24),
                const Text(
                  'CAREER SUITE',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 12),
                _buildFeaturesGrid(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeProgressCard(BuildContext context) {
    final progressValue = _progressPercentage / 100.0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border, width: 1),
        gradient: RadialGradient(
          center: const Alignment(0.85, -0.7),
          radius: 1.1,
          colors: [
            AppColors.primary.withValues(alpha: 0.18),
            AppColors.surfaceCard,
          ],
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: TextSpan(
                    style: AppTextStyles.h2.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                    ),
                    children: [
                      const TextSpan(
                        text: 'Welcome back,\n',
                        style: TextStyle(color: AppColors.textPrimary),
                      ),
                      TextSpan(
                        text: _isLoadingInitial ? '...' : _userName,
                        style: const TextStyle(color: AppColors.primaryLight),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _isOnboardingCompleted
                      ? 'Your learning profile is ready. Explore your roadmap and career tools.'
                      : 'Complete your account setup to unlock AI career readiness insights.',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pushNamed(
                      _isOnboardingCompleted
                          ? AppRoutes.profile
                          : AppRoutes.setupTerms,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 42),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 0,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _isOnboardingCompleted
                            ? 'View Profile'
                            : 'Complete Setup',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.arrow_forward_rounded, size: 16),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          // Circular Progress Ring (matching UserHome.jsx)
          SizedBox(
            width: 88,
            height: 88,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 84,
                  height: 84,
                  child: CircularProgressIndicator(
                    value: progressValue,
                    strokeWidth: 7,
                    backgroundColor: AppColors.surfaceElevated,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.primaryLight,
                    ),
                    strokeCap: StrokeCap.round,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$_progressPercentage%',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Text(
                      'Setup',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveTrackCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border, width: 1),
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
                  color: AppColors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.primaryLight.withValues(alpha: 0.35),
                  ),
                ),
                child: const Text(
                  'ACTIVE TRACK',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryLight,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              const Text(
                '35% Completed',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryLight,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _trackName,
            style: AppTextStyles.h3.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Milestone 2: Modern Framework & State Architecture',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: const LinearProgressIndicator(
              value: 0.35,
              minHeight: 7,
              backgroundColor: AppColors.surfaceElevated,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () =>
                      Navigator.of(context).pushNamed(AppRoutes.roadmaps),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 42),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 0,
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.play_arrow_rounded, size: 18),
                      SizedBox(width: 4),
                      Text(
                        AppStrings.homeContinueLesson,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: () =>
                    Navigator.of(context).pushNamed(AppRoutes.roadmaps),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  backgroundColor: AppColors.surfaceElevated,
                  side: const BorderSide(color: AppColors.border),
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Roadmaps',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturesGrid(BuildContext context) {
    final features = [
      {
        'title': 'ATS',
        'subtitle': 'Craft an ATS-friendly resume tailored for tech roles.',
        'icon': Icons.description_outlined,
        'onTap': () => _showFeatureDialog(
              context,
              title: 'ATS Resume Scanner',
              description:
                  'Evaluate your CV against modern hiring algorithms and get instant ATS compliance fixes.',
            ),
      },
      {
        'title': 'Gap Analysis',
        'subtitle': 'Evaluate your skills against real-time market demands.',
        'icon': Icons.analytics_outlined,
        'onTap': () => Navigator.of(context).pushNamed(AppRoutes.analysis),
      },
      {
        'title': 'Recommendation',
        'subtitle': 'Get a personalized, AI-driven career roadmap.',
        'icon': Icons.auto_awesome_outlined,
        'onTap': () => Navigator.of(context).pushNamed(AppRoutes.roadmaps),
      },
      {
        'title': 'Job Matching',
        'subtitle': 'Explore roles that match your verified skill profile.',
        'icon': Icons.work_outline_rounded,
        'onTap': () => Navigator.of(context).pushNamed(AppRoutes.projects),
      },
    ];

    final screenWidth = MediaQuery.of(context).size.width;
    final childRatio = screenWidth < 360 ? 1.0 : (screenWidth < 400 ? 1.08 : 1.15);

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: features.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: childRatio,
      ),
      itemBuilder: (context, index) {
        final f = features[index];
        return InkWell(
          onTap: f['onTap'] as VoidCallback,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Icon(
                        f['icon'] as IconData,
                        size: 20,
                        color: AppColors.primaryLight,
                      ),
                    ),
                    if (!_isOnboardingCompleted)
                      const Icon(
                        Icons.lock_outline_rounded,
                        size: 16,
                        color: AppColors.textMuted,
                      ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      f['title'] as String,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      f['subtitle'] as String,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildNavigationDrawer(BuildContext context) {
    return Drawer(
      backgroundColor: AppColors.background,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
              decoration: const BoxDecoration(
                color: AppColors.surfaceCard,
                border: Border(
                  bottom: BorderSide(color: AppColors.border, width: 1),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SkillPilotLogo.compact(
                    backgroundColor: AppColors.surfaceElevated,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _trackName,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12.5,
                      color: AppColors.primaryLight,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 12),
                children: [
                  _buildDrawerItem(
                    icon: Icons.home_rounded,
                    title: 'Home Dashboard',
                    isSelected: true,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  _buildDrawerItem(
                    icon: Icons.analytics_outlined,
                    title: 'AI Career Analysis',
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).pushNamed(AppRoutes.analysis);
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.hub_outlined,
                    title: 'Roadmaps',
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).pushNamed(AppRoutes.roadmaps);
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.code_rounded,
                    title: 'Projects & Lab',
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).pushNamed(AppRoutes.projects);
                    },
                  ),
                  const Divider(color: AppColors.border, height: 24),
                  _buildDrawerItem(
                    icon: Icons.person_outline_rounded,
                    title: 'Career Profile',
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).pushNamed(AppRoutes.profile);
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.security_rounded,
                    title: 'Security & Privacy',
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.of(context)
                          .pushNamed(AppRoutes.securityPrivacy);
                    },
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: AppColors.border, width: 1),
                ),
              ),
              child: ListTile(
                leading: const Icon(
                  Icons.logout_rounded,
                  color: AppColors.error,
                  size: 20,
                ),
                title: const Text(
                  'Sign Out',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.error,
                  ),
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  _onSignOut(context);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool isSelected = false,
  }) {
    return ListTile(
      leading: Icon(
        icon,
        size: 20,
        color: isSelected ? AppColors.primaryLight : AppColors.textSecondary,
      ),
      title: Text(
        title,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 13.5,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          color: isSelected ? AppColors.primaryLight : AppColors.textPrimary,
        ),
      ),
      onTap: onTap,
    );
  }
}
