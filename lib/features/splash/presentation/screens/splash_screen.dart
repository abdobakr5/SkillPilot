import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/databases/cache_helper.dart';
import '../../../../core/databases/secure_storage_helper.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/deep_link_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/app_constants.dart';
import '../../../../core/utils/app_strings.dart';
import '../../../setup/data/datasources/profile_remote_data_source.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _revealAnimation;
  late Animation<double> _pulseAnimation;
  late Animation<double> _shimmerAnimation;
  late Animation<double> _glowAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _titleSlideAnimation;
  late Animation<double> _taglineFadeAnimation;
  late Animation<double> _progressAnimation;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4000),
    );

    _scaleAnimation = Tween<double>(begin: 0.82, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.45, curve: Curves.easeOutBack),
      ),
    );

    _revealAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.05, 0.42, curve: Curves.easeInOutCubic),
      ),
    );

    _pulseAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 45),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.35), weight: 55),
    ]).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.36, 0.65, curve: Curves.easeInOut),
      ),
    );

    _shimmerAnimation = Tween<double>(begin: -0.4, end: 1.4).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.50, 0.78, curve: Curves.easeInOut),
      ),
    );

    _glowAnimation = Tween<double>(begin: 18.0, end: 48.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.2, 0.8, curve: Curves.easeInOut),
      ),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.35, 0.65, curve: Curves.easeOut),
      ),
    );

    _titleSlideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.35),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.35, 0.65, curve: Curves.easeOutCubic),
      ),
    );

    _taglineFadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.48, 0.75, curve: Curves.easeIn),
      ),
    );

    _progressAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.40, 0.95, curve: Curves.easeInOutCubic),
      ),
    );

    _controller.forward().then((_) {
      _navigateNext();
    });
  }

  Future<void> _navigateNext() async {
    if (!mounted) return;

    // Check if a deep link was clicked while launching
    final deepLinkService = sl<DeepLinkService>();
    if (deepLinkService.pendingResetCredentials != null) {
      final creds = deepLinkService.pendingResetCredentials!;
      deepLinkService.pendingResetCredentials = null;
      Navigator.of(context).pushReplacementNamed(
        AppRoutes.setNewPassword,
        arguments: creds,
      );
      return;
    }

    final secureStorage = sl<SecureStorageHelper>();
    final token = await secureStorage.getAccessToken();
    final isFirstLaunch =
        CacheHelper.getData(key: AppConstants.isFirstTimeLaunch) ?? true;

    if (!mounted) return;

    if (token != null && token.isNotEmpty) {
      try {
        final status =
            await sl<ProfileRemoteDataSource>().getOnboardingStatus();
        if (!mounted) return;

        if (status.isOnboardingCompleted) {
          Navigator.of(context).pushReplacementNamed(AppRoutes.home);
          return;
        } else if (status.hasSelectedTrack) {
          Navigator.of(context).pushReplacementNamed(
            AppRoutes.setupProfile,
            arguments: {'trackTitle': status.selectedTrackName},
          );
          return;
        } else if (status.hasAcceptedTerms) {
          Navigator.of(context).pushReplacementNamed(AppRoutes.setupTracks);
          return;
        } else {
          Navigator.of(context).pushReplacementNamed(AppRoutes.setupTerms);
          return;
        }
      } catch (_) {
        if (!mounted) return;
        Navigator.of(context).pushReplacementNamed(AppRoutes.home);
        return;
      }
    }

    if (isFirstLaunch) {
      Navigator.of(context).pushReplacementNamed(AppRoutes.onboarding);
    } else {
      Navigator.of(context).pushReplacementNamed(AppRoutes.auth);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Ambient Radar Rings & Glassmorphism Glow
          Center(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: const Size(320, 320),
                      painter: _RadarRingsPainter(
                        progress: _controller.value,
                        color: AppColors.primaryLight,
                      ),
                    ),
                    Container(
                      width: 240,
                      height: 240,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(
                              alpha: 0.14 + (_pulseAnimation.value * 0.14),
                            ),
                            blurRadius: _glowAnimation.value + 55,
                            spreadRadius: 16,
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),

          // Central Content
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(flex: 3),

                // Animated SkillPilot Logo Card (Path Reveal + Glow Pulse + Shimmer)
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    final shimmerPos = _shimmerAnimation.value;
                    return Transform.scale(
                      scale: _scaleAnimation.value,
                      child: Container(
                        width: 108,
                        height: 108,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceCard,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: Color.lerp(
                              AppColors.border,
                              AppColors.primaryLight,
                              _pulseAnimation.value * 0.55,
                            )!,
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(
                                alpha: 0.25 + (_pulseAnimation.value * 0.35),
                              ),
                              blurRadius: _glowAnimation.value +
                                  (_pulseAnimation.value * 16),
                              spreadRadius: -2,
                            ),
                          ],
                        ),
                        child: ClipPath(
                          clipper: _DiagonalRevealClipper(
                            progress: _revealAnimation.value,
                          ),
                          child: ShaderMask(
                            blendMode: BlendMode.srcATop,
                            shaderCallback: (bounds) {
                              return LinearGradient(
                                begin: Alignment.bottomLeft,
                                end: Alignment.topRight,
                                stops: [
                                  (shimmerPos - 0.18).clamp(0.0, 1.0),
                                  shimmerPos.clamp(0.0, 1.0),
                                  (shimmerPos + 0.18).clamp(0.0, 1.0),
                                ],
                                colors: [
                                  Colors.transparent,
                                  Colors.white.withValues(alpha: 0.45),
                                  Colors.transparent,
                                ],
                              ).createShader(bounds);
                            },
                            child: Image.asset(
                              'assets/images/logo_mark.png',
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 24),

                // SkillPilot Brand Title (Slide + Fade)
                SlideTransition(
                  position: _titleSlideAnimation,
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceCard.withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border, width: 1),
                      ),
                      child: const Text(
                        AppStrings.appName,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // Tagline
                FadeTransition(
                  opacity: _taglineFadeAnimation,
                  child: const Text(
                    AppStrings.appTagline,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      fontWeight: FontWeight.normal,
                      color: AppColors.textSecondary,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),

                const Spacer(flex: 3),

                // Sleek Linear Progress Bar
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    return Container(
                      width: 140,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceCard,
                        borderRadius: BorderRadius.circular(2),
                        border: Border.all(color: AppColors.border, width: 0.5),
                      ),
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: _progressAnimation.value.clamp(0.0, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                AppColors.primaryDark,
                                AppColors.primary,
                                AppColors.primaryLight,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(2),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withOpacity(0.6),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 16),

                // Version text
                FadeTransition(
                  opacity: _fadeAnimation,
                  child: Text(
                    '${AppStrings.splashVersionPrefix}${AppConstants.appVersion}',
                    style: AppTextStyles.code.copyWith(
                      color: AppColors.textSecondary.withOpacity(0.6),
                      fontSize: 11,
                    ),
                  ),
                ),

                const SizedBox(height: 32),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Progressively reveals the S-arrow from bottom-left to top-right
/// along its natural upward trajectory.
class _DiagonalRevealClipper extends CustomClipper<Path> {
  final double progress;

  const _DiagonalRevealClipper({required this.progress});

  @override
  Path getClip(Size size) {
    final p = progress.clamp(0.0, 1.0);
    if (p >= 1.0) {
      return Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    }
    if (p <= 0.0) {
      return Path();
    }

    // Sweeps a diagonal half-plane from (0, height) toward (width, 0)
    final span = (size.width + size.height) * p;
    return Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height - span)
      ..lineTo(span, size.height)
      ..close();
  }

  @override
  bool shouldReclip(_DiagonalRevealClipper oldClipper) {
    return oldClipper.progress != progress;
  }
}

/// Draws subtle expanding radar/navigation rings behind the SkillPilot logo.
class _RadarRingsPainter extends CustomPainter {
  final double progress;
  final Color color;

  const _RadarRingsPainter({
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width / 2;

    const ringCount = 3;
    for (int i = 0; i < ringCount; i++) {
      final offsetProgress = ((progress * 1.4) - (i * 0.28)).clamp(0.0, 1.0);
      if (offsetProgress <= 0.0 || offsetProgress >= 1.0) continue;

      final radius = 56.0 + (maxRadius - 56.0) * offsetProgress;
      final opacity = (1.0 - offsetProgress) * 0.22;

      final paint = Paint()
        ..color = color.withValues(alpha: opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;

      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(_RadarRingsPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
