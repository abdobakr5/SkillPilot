import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/databases/secure_storage_helper.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_status_dialog.dart';
import '../../../auth/data/datasources/auth_remote_data_source.dart';
import '../../../auth/data/services/oauth_service.dart';
import '../../../repositories/data/models/repository_model.dart';
import '../../../setup/data/datasources/profile_remote_data_source.dart';
import '../../../setup/data/models/profile_models.dart';

class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({super.key});

  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  int _selectedTab = 0; // 0: GitHub, 1: Manual & CV
  bool _isLoading = true;
  bool _isSyncing = false;
  bool _isConnectingGitHub = false;
  bool _featuredOnly = false;
  String _searchQuery = '';

  String? _gitHubUsername;
  List<UserRepositoryModel> _repositories = [];
  List<ProfileProjectModel> _manualProjects = [];

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    setState(() => _isLoading = true);

    try {
      final gitHubUser = await sl<SecureStorageHelper>().getGitHubUsername();
      _gitHubUsername = gitHubUser;

      // 1. Load GitHub repositories
      try {
        final repos =
            await repositoriesRemoteDataSource.getRepositories();
        _repositories = repos;

        if ((_gitHubUsername == null || _gitHubUsername!.isEmpty) &&
            repos.isNotEmpty) {
          for (final r in repos) {
            if (r.fullName.contains('/')) {
              final owner = r.fullName.split('/')[0].trim();
              if (owner.isNotEmpty) {
                _gitHubUsername = owner;
                await sl<SecureStorageHelper>().saveGitHubUsername(owner);
                break;
              }
            }
          }
        }
      } catch (e, stack) {
        debugPrint('Error loading repositories on init: $e\n$stack');
      }

      // 2. Load manual / CV projects from profile
      try {
        final profile = await sl<ProfileRemoteDataSource>().getProfile();
        _manualProjects = List.from(profile.projects);
      } catch (e, stack) {
        debugPrint('Error loading profile projects on init: $e\n$stack');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _connectGitHub() async {
    setState(() => _isConnectingGitHub = true);
    try {
      final code = await sl<OAuthService>().signInWithGitHub();
      if (code == null) {
        if (mounted) setState(() => _isConnectingGitHub = false);
        return;
      }

      final authModel =
          await sl<AuthRemoteDataSource>().loginWithGitHub(code: code);

      final username = authModel.user.gitHubUsername ??
          (authModel.user.userName ?? 'github_user');

      await sl<SecureStorageHelper>().saveGitHubUsername(username);
      if (authModel.refreshToken != null) {
        await sl<SecureStorageHelper>().saveTokens(
          accessToken: authModel.accessToken,
          refreshToken: authModel.refreshToken!,
        );
      } else {
        await sl<SecureStorageHelper>().write(
          key: SecureStorageHelper.keyAccessToken,
          value: authModel.accessToken,
        );
      }

      if (!mounted) return;
      setState(() {
        _gitHubUsername = username;
        _isConnectingGitHub = false;
      });

      // Fetch newly available repositories
      await _syncRepositories(silent: true);

      if (!mounted) return;
      AppStatusDialog.show(
        context: context,
        title: 'GitHub Connected Successfully',
        message:
            'Your GitHub account (@$username) is linked. Your repositories are now loaded.',
        buttonText: 'Awesome',
        type: StatusDialogType.success,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isConnectingGitHub = false);
      AppStatusDialog.show(
        context: context,
        title: 'Connection Failed',
        message:
            'Could not link your GitHub account right now. Please try again.',
        buttonText: 'OK',
        type: StatusDialogType.error,
      );
    }
  }

  Future<void> _syncRepositories({bool silent = false}) async {
    setState(() => _isSyncing = true);
    try {
      List<UserRepositoryModel> repos = [];
      try {
        repos = await repositoriesRemoteDataSource.syncRepositories();
      } catch (syncErr) {
        debugPrint('Sync upstream endpoint note: $syncErr');
        // Fallback to fetch stored repositories from backend database
        repos = await repositoriesRemoteDataSource.getRepositories();
      }

      if (repos.isEmpty) {
        // Double check getRepositories in case sync returned an empty list
        try {
          final dbRepos = await repositoriesRemoteDataSource.getRepositories();
          if (dbRepos.isNotEmpty) {
            repos = dbRepos;
          }
        } catch (_) {}
      }

      if (!mounted) return;
      setState(() {
        _repositories = repos;
        _isSyncing = false;
      });

      if (!silent && mounted) {
        AppStatusDialog.show(
          context: context,
          title: 'Repositories Synced',
          message:
              '${repos.length} repositories are now up to date with your GitHub account.',
          buttonText: 'Done',
          type: StatusDialogType.success,
        );
      }
    } catch (e, stack) {
      debugPrint('Sync exception: $e\n$stack');
      if (!mounted) return;
      setState(() => _isSyncing = false);
      if (!silent) {
        AppStatusDialog.show(
          context: context,
          title: 'Sync Notice',
          message:
              'Showing ${_repositories.length} loaded repositories. Please check your network connection if new repositories are missing.',
          buttonText: 'OK',
          type: StatusDialogType.info,
        );
      }
    }
  }

  Future<void> _toggleFeatured(UserRepositoryModel repo) async {
    final previousFeatured = repo.isFeatured;
    final targetFeatured = !previousFeatured;
    final idx = _repositories.indexWhere((r) => r.id == repo.id);

    // Immediate optimistic update
    if (idx != -1) {
      setState(() {
        _repositories[idx] = repo.copyWith(isFeatured: targetFeatured);
      });
    }

    try {
      final newFeatured =
          await repositoriesRemoteDataSource.toggleFeatured(repo.id);

      if (idx != -1 && mounted) {
        setState(() {
          _repositories[idx] = repo.copyWith(isFeatured: newFeatured);
        });
      }
    } catch (_) {
      // Revert on error
      if (idx != -1 && mounted) {
        setState(() {
          _repositories[idx] = repo;
        });
      }
    }
  }

  Future<void> _openRepoUrl(String url) async {
    if (url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _showAddManualProjectDialog() {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final tagsCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.border),
        ),
        title: const Text(
          'Add Project or Experience',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDialogField(
                label: 'PROJECT TITLE',
                hint: 'e.g. Distributed KV Store',
                controller: titleCtrl,
              ),
              const SizedBox(height: 12),
              _buildDialogField(
                label: 'DESCRIPTION & IMPACT',
                hint: 'Architected async Raft consensus with sub-5ms latency.',
                controller: descCtrl,
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              _buildDialogField(
                label: 'TECH TAGS (COMMA-SEPARATED)',
                hint: 'Rust, Tokio, gRPC, Docker',
                controller: tagsCtrl,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              if (titleCtrl.text.trim().isEmpty) return;
              final tags = tagsCtrl.text
                  .split(',')
                  .map((t) => t.trim())
                  .where((t) => t.isNotEmpty)
                  .toList();

              final newProject = ProfileProjectModel(
                title: titleCtrl.text.trim(),
                description: descCtrl.text.trim(),
                tags: tags,
              );

              setState(() {
                _manualProjects.add(newProject);
              });
              Navigator.of(ctx).pop();

              // Save to backend profile
              try {
                final ds = sl<ProfileRemoteDataSource>();
                final profile = await ds.getProfile();
                await ds.saveProfile(
                  ProfileDataModel(
                    basicInfo: profile.basicInfo,
                    education: profile.education,
                    projects: _manualProjects,
                    skills: profile.skills,
                  ),
                );
              } catch (_) {}
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size(80, 38),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _deleteManualProject(int index) async {
    setState(() => _manualProjects.removeAt(index));
    try {
      final ds = sl<ProfileRemoteDataSource>();
      final profile = await ds.getProfile();
      await ds.saveProfile(
        ProfileDataModel(
          basicInfo: profile.basicInfo,
          education: profile.education,
          projects: _manualProjects,
          skills: profile.skills,
        ),
      );
    } catch (_) {}
  }

  Widget _buildDialogField({
    required String label,
    required String hint,
    required TextEditingController controller,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'JetBrains Mono',
            fontSize: 9.5,
            fontWeight: FontWeight.bold,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 5),
        TextField(
          controller: controller,
          maxLines: maxLines,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            color: AppColors.textPrimary,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: AppColors.textSecondary.withOpacity(0.5),
            ),
            filled: true,
            fillColor: AppColors.background,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.border),
            ),
          ),
        ),
      ],
    );
  }

  Color _getLanguageColor(String? language) {
    switch (language?.toLowerCase()) {
      case 'dart':
        return const Color(0xFF00B4AB);
      case 'typescript':
        return const Color(0xFF3178C6);
      case 'javascript':
        return const Color(0xFFF7DF1E);
      case 'python':
        return const Color(0xFF3572A5);
      case 'c#':
      case 'csharp':
        return const Color(0xFF178600);
      case 'c++':
      case 'cpp':
        return const Color(0xFFF34B7D);
      case 'c':
        return const Color(0xFF555555);
      case 'java':
        return const Color(0xFFB07219);
      case 'html':
        return const Color(0xFFE34C26);
      case 'css':
        return const Color(0xFF563D7C);
      case 'go':
        return const Color(0xFF00ADD8);
      case 'rust':
        return const Color(0xFFDEA584);
      case 'kotlin':
        return const Color(0xFFA97BFF);
      case 'swift':
        return const Color(0xFFF05138);
      case 'php':
        return const Color(0xFF4F5D95);
      case 'r':
        return const Color(0xFF198CE7);
      default:
        return AppColors.primaryLight;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded,
              color: AppColors.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Projects & Repositories',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        actions: [
          if (_selectedTab == 0 &&
              _gitHubUsername != null &&
              _gitHubUsername!.isNotEmpty)
            IconButton(
              icon: _isSyncing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                            AppColors.primaryLight),
                      ),
                    )
                  : const Icon(Icons.sync_rounded,
                      color: AppColors.primaryLight),
              tooltip: 'Sync Repositories',
              onPressed: _isSyncing ? null : () => _syncRepositories(),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            )
          : SafeArea(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. GitHub Connection Status Banner
                    _buildGitHubHeaderBanner(),

                    const SizedBox(height: 20),

                    // 2. Segmented Navigation Tabs
                    _buildSegmentedTabs(),

                    const SizedBox(height: 16),

                    // 3. Tab Body
                    if (_selectedTab == 0)
                      _buildGitHubTabBody()
                    else
                      _buildManualTabBody(),

                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildGitHubHeaderBanner() {
    final isConnected = _gitHubUsername != null && _gitHubUsername!.isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isConnected
              ? AppColors.primary.withOpacity(0.4)
              : AppColors.border,
          width: isConnected ? 1.2 : 1.0,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isConnected
                  ? AppColors.primary.withOpacity(0.15)
                  : AppColors.background,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isConnected
                    ? AppColors.primary.withOpacity(0.35)
                    : AppColors.border,
              ),
            ),
            child: const Icon(
              Icons.terminal_rounded,
              color: AppColors.textPrimary,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        isConnected
                            ? '@$_gitHubUsername'
                            : 'Connect GitHub Account',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily:
                              isConnected ? 'JetBrains Mono' : 'Inter',
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (isConnected) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.success.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: AppColors.success.withOpacity(0.4),
                            width: 0.8,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: AppColors.success,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Text(
                              'SYNCED',
                              style: TextStyle(
                                fontFamily: 'JetBrains Mono',
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: AppColors.success,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  isConnected
                      ? '${_repositories.length} public repositories linked'
                      : 'Sync live repositories, track star metrics & languages',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (isConnected)
            OutlinedButton.icon(
              onPressed: _isSyncing ? null : () => _syncRepositories(),
              icon: _isSyncing
                  ? const SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                            AppColors.primaryLight),
                      ),
                    )
                  : const Icon(Icons.sync_rounded, size: 14),
              label: Text(_isSyncing ? 'Syncing' : 'Sync'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryLight,
                side: const BorderSide(color: AppColors.primary),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                minimumSize: const Size(0, 32),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            )
          else
            ElevatedButton.icon(
              onPressed: _isConnectingGitHub ? null : _connectGitHub,
              icon: _isConnectingGitHub
                  ? const SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Icon(Icons.link_rounded, size: 14),
              label: Text(_isConnectingGitHub ? 'Connecting' : 'Connect'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                minimumSize: const Size(0, 32),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
                elevation: 0,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSegmentedTabs() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildTabButton(
              index: 0,
              title: 'GitHub Repositories',
              count: _repositories.length,
              icon: Icons.code_rounded,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _buildTabButton(
              index: 1,
              title: 'Manual & CV Projects',
              count: _manualProjects.length,
              icon: Icons.folder_outlined,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton({
    required int index,
    required String title,
    required int count,
    required IconData icon,
  }) {
    final isSelected = _selectedTab == index;

    return InkWell(
      onTap: () => setState(() => _selectedTab = index),
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withOpacity(0.18) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? AppColors.primary.withOpacity(0.5) : Colors.transparent,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 15,
              color: isSelected ? AppColors.primaryLight : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? AppColors.textPrimary : AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primary.withOpacity(0.25)
                    : AppColors.background,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontFamily: 'JetBrains Mono',
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? AppColors.primaryLight : AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGitHubTabBody() {
    final isConnected = _gitHubUsername != null && _gitHubUsername!.isNotEmpty;

    if (!isConnected) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.terminal_rounded,
                color: AppColors.primaryLight,
                size: 32,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'No GitHub Account Connected',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Connect your GitHub profile to showcase your live repositories, star ratings, and stack metrics directly inside SkillPilot.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: AppColors.textSecondary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: _isConnectingGitHub ? null : _connectGitHub,
              icon: _isConnectingGitHub
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Icon(Icons.link_rounded, size: 16),
              label: Text(_isConnectingGitHub
                  ? 'Connecting...'
                  : 'Connect GitHub Now'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                elevation: 0,
              ),
            ),
          ],
        ),
      );
    }

    final filteredRepos = _repositories.where((r) {
      if (_featuredOnly && !r.isFeatured) return false;
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchesName = r.name.toLowerCase().contains(q);
        final matchesDesc =
            r.description != null && r.description!.toLowerCase().contains(q);
        final matchesLang = r.primaryLanguage != null &&
            r.primaryLanguage!.toLowerCase().contains(q);
        return matchesName || matchesDesc || matchesLang;
      }
      return true;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Search Input
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: TextField(
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              color: AppColors.textPrimary,
            ),
            decoration: const InputDecoration(
              hintText: 'Search repositories by name or language...',
              hintStyle: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
              prefixIcon: Icon(Icons.search_rounded,
                  size: 18, color: AppColors.textSecondary),
              border: InputBorder.none,
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              isDense: true,
            ),
            onChanged: (val) {
              setState(() => _searchQuery = val.trim());
            },
          ),
        ),

        // Filter Row
        Row(
          children: [
            Wrap(
              spacing: 6,
              children: [
                ChoiceChip(
                  label: Text('All (${_repositories.length})'),
                  selected: !_featuredOnly,
                  onSelected: (val) {
                    setState(() => _featuredOnly = false);
                  },
                  selectedColor: AppColors.primary.withOpacity(0.2),
                  backgroundColor: AppColors.surfaceCard,
                  labelStyle: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    fontWeight:
                        !_featuredOnly ? FontWeight.bold : FontWeight.w500,
                    color: !_featuredOnly
                        ? AppColors.primaryLight
                        : AppColors.textSecondary,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                    side: BorderSide(
                      color:
                          !_featuredOnly ? AppColors.primary : AppColors.border,
                    ),
                  ),
                ),
                ChoiceChip(
                  label: Text(
                      'Featured (${_repositories.where((r) => r.isFeatured).length})'),
                  selected: _featuredOnly,
                  onSelected: (val) {
                    setState(() => _featuredOnly = true);
                  },
                  selectedColor: AppColors.primary.withOpacity(0.2),
                  backgroundColor: AppColors.surfaceCard,
                  labelStyle: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    fontWeight:
                        _featuredOnly ? FontWeight.bold : FontWeight.w500,
                    color: _featuredOnly
                        ? AppColors.primaryLight
                        : AppColors.textSecondary,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                    side: BorderSide(
                      color:
                          _featuredOnly ? AppColors.primary : AppColors.border,
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              '${filteredRepos.length} Repos',
              style: const TextStyle(
                fontFamily: 'JetBrains Mono',
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // Repositories List
        if (filteredRepos.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                const Icon(Icons.inventory_2_outlined,
                    size: 28, color: AppColors.textSecondary),
                const SizedBox(height: 10),
                Text(
                  _featuredOnly
                      ? 'No featured repositories yet.\nTap the star icon on any repository to feature it.'
                      : 'No repositories found for @$_gitHubUsername.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                if (_featuredOnly)
                  OutlinedButton.icon(
                    onPressed: () => setState(() => _featuredOnly = false),
                    icon: const Icon(Icons.star_outline_rounded,
                        size: 14, color: Colors.amber),
                    label: const Text('View All Repositories to Feature'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.amber,
                      side: const BorderSide(color: Colors.amber),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 9),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  )
                else
                  OutlinedButton.icon(
                    onPressed: _isSyncing ? null : () => _syncRepositories(),
                    icon: const Icon(Icons.sync_rounded, size: 14),
                    label: const Text('Sync with GitHub'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primaryLight,
                      side: const BorderSide(color: AppColors.primary),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 9),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
              ],
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: filteredRepos.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final repo = filteredRepos[index];
              return _buildRepositoryCard(repo);
            },
          ),
      ],
    );
  }

  Widget _buildRepositoryCard(UserRepositoryModel repo) {
    final langColor = _getLanguageColor(repo.primaryLanguage);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: repo.isFeatured
              ? AppColors.primary.withOpacity(0.6)
              : AppColors.border,
          width: repo.isFeatured ? 1.3 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(
                      Icons.book_outlined,
                      size: 16,
                      color: AppColors.primaryLight,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: InkWell(
                        onTap: () => _openRepoUrl(repo.htmlUrl),
                        child: Text(
                          repo.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'JetBrains Mono',
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                    if (repo.isFeatured) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: AppColors.primary.withOpacity(0.4),
                            width: 0.8,
                          ),
                        ),
                        child: const Text(
                          'FEATURED',
                          style: TextStyle(
                            fontFamily: 'JetBrains Mono',
                            fontSize: 8.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryLight,
                          ),
                        ),
                      ),
                    ],
                    if (repo.isFork) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Text(
                          'FORK',
                          style: TextStyle(
                            fontFamily: 'JetBrains Mono',
                            fontSize: 8.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                icon: Icon(
                  repo.isFeatured
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  size: 20,
                  color:
                      repo.isFeatured ? Colors.amber : AppColors.textSecondary,
                ),
                tooltip: repo.isFeatured
                    ? 'Featured on profile (Tap to unfeature)'
                    : 'Feature on profile (Tap to feature)',
                onPressed: () => _toggleFeatured(repo),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                splashRadius: 18,
              ),
            ],
          ),
          if (repo.description != null && repo.description!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              repo.description!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                height: 1.4,
                color: AppColors.textSecondary.withOpacity(0.9),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              if (repo.primaryLanguage != null &&
                  repo.primaryLanguage!.isNotEmpty) ...[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: langColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  repo.primaryLanguage!,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 14),
              ],
              if (repo.stargazersCount > 0) ...[
                const Icon(Icons.star_outline_rounded,
                    size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 3),
                Text(
                  '${repo.stargazersCount}',
                  style: const TextStyle(
                    fontFamily: 'JetBrains Mono',
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 12),
              ],
              if (repo.forksCount > 0) ...[
                const Icon(Icons.fork_right_rounded,
                    size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 2),
                Text(
                  '${repo.forksCount}',
                  style: const TextStyle(
                    fontFamily: 'JetBrains Mono',
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 12),
              ],
              const Spacer(),
              InkWell(
                onTap: () => _openRepoUrl(repo.htmlUrl),
                borderRadius: BorderRadius.circular(4),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Row(
                    children: const [
                      Text(
                        'View on GitHub',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.primaryLight,
                        ),
                      ),
                      SizedBox(width: 3),
                      Icon(Icons.open_in_new_rounded,
                          size: 12, color: AppColors.primaryLight),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildManualTabBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'CV & MANUALLY LOGGED PROJECTS',
              style: TextStyle(
                fontFamily: 'JetBrains Mono',
                fontSize: 10.5,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.8,
                color: AppColors.primaryLight,
              ),
            ),
            InkWell(
              onTap: _showAddManualProjectDialog,
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Row(
                  children: const [
                    Icon(Icons.add, size: 15, color: AppColors.primaryLight),
                    SizedBox(width: 4),
                    Text(
                      'Add Project',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryLight,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_manualProjects.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                const Icon(Icons.folder_open_rounded,
                    size: 28, color: AppColors.textSecondary),
                const SizedBox(height: 10),
                const Text(
                  'No manual projects logged yet.',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: _showAddManualProjectDialog,
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Add First Project'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 0,
                  ),
                ),
              ],
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _manualProjects.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final proj = _manualProjects[index];
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceCard,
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
                            proj.title ?? 'Project Title',
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded,
                              size: 18),
                          color: AppColors.textSecondary,
                          onPressed: () => _deleteManualProject(index),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          splashRadius: 18,
                        ),
                      ],
                    ),
                    if (proj.description != null &&
                        proj.description!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        proj.description!,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          height: 1.4,
                          color: AppColors.textSecondary.withOpacity(0.9),
                        ),
                      ),
                    ],
                    if (proj.tags.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: proj.tags
                            .map((t) => Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppColors.background,
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(
                                        color: AppColors.border, width: 0.8),
                                  ),
                                  child: Text(
                                    t,
                                    style: const TextStyle(
                                      fontFamily: 'JetBrains Mono',
                                      fontSize: 10,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ))
                            .toList(),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}
