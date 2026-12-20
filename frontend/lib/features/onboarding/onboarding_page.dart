import 'package:frontend/core/di/theme.dart';
import 'package:frontend/core/widgets/common/language_picker.dart';
import 'package:frontend/core/config/app_properties.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:frontend/app/routers.dart';
import 'package:frontend/core/di/app_dependencies.dart';
import 'package:frontend/core/storage/secure_storage.dart';
import 'package:frontend/features/login/models/login_models.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key, this.secureStorage});

  final SecureStorage? secureStorage;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _pageController = PageController();
  late final SecureStorage _storage =
      widget.secureStorage ?? AppDependencies.secureStorage;
  int _currentPage = 0;
  bool _finishing = false;

  List<OnboardingData> get _pages => [
    OnboardingData(
      title: AppCopy.text('text.smart_health_tracking_349ab115'),
      description: AppCopy.text(
        'text.monitor_your_health_vitals_and_inr_levels_with_p_dd0260ab',
      ),
      image: 'asset.onboardingTracking',
    ),
    OnboardingData(
      title: AppCopy.text('text.team_collaboration_9a5f44c9'),
      description: AppCopy.text(
        'text.work_together_efficiently_and_manage_your_health_14244bbc',
      ),
      image: 'asset.onboardingCollaboration',
    ),
    OnboardingData(
      title: AppCopy.text('text.real_time_alerts_fbbb77b4'),
      description: AppCopy.text(
        'text.stay_informed_with_instant_notifications_for_you_4408f4ba',
      ),
      image: 'asset.onboardingAlerts',
    ),
  ];

  void _onPageChanged(int index) {
    setState(() {
      _currentPage = index;
    });
  }

  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _finishOnboarding();
    }
  }

  void _previousPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  String? _routeFromArguments(dynamic args) {
    if (args is String) {
      final normalized = args.trim().toUpperCase();
      if (normalized == 'ADMIN') return AppRoutes.adminDashboard;
      if (normalized == 'DOCTOR') return AppRoutes.doctorDashboard;
      if (normalized == 'PATIENT') return AppRoutes.patient;
      return null;
    }

    // Legacy argument shape from login flow: bool isDoctor.
    if (args is bool) {
      return args ? AppRoutes.doctorDashboard : AppRoutes.patient;
    }

    return null;
  }

  Future<String?> _routeFromPersistedSession() async {
    final token = await _storage.readToken();
    final userJson = await _storage.readUser();
    if (token == null || token.isEmpty || userJson == null) return null;

    final user = UserModel.fromJson(userJson);
    if (!user.isActive) return null;
    if (user.isAdmin) return AppRoutes.adminDashboard;
    if (user.isDoctor) return AppRoutes.doctorDashboard;
    if (user.isPatient) return AppRoutes.patient;
    return null;
  }

  Future<void> _finishOnboarding() async {
    if (_finishing) return;
    _finishing = true;
    final args = ModalRoute.of(context)?.settings.arguments;
    final routeFromArgs = _routeFromArguments(args);

    String route = routeFromArgs ?? AppRoutes.patient;
    if (routeFromArgs == null) {
      try {
        route = await _routeFromPersistedSession() ?? AppRoutes.patient;
      } catch (_) {
        route = AppRoutes.patient;
      }
    }

    // Persist first so a later crash/navigation still skips onboarding next time.
    try {
      await _storage.markOnboardingCompleted();
    } catch (_) {
      // Navigation must continue even if persistence fails once.
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(route);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            const LanguagePicker(),
            // Skip Button
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: TextButton(
                  onPressed: _finishOnboarding,
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFF1E1E5E),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    AppCopy.text('text.skip_c197c7e2'),
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),

            // Page View
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pages.length,
                onPageChanged: _onPageChanged,
                itemBuilder: (context, index) {
                  return OnboardingContent(data: _pages[index]);
                },
              ),
            ),

            // Bottom Navigation
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Back Button
                  _buildNavButton(
                    icon: Icons.chevron_left,
                    tooltip: AppCopy.label('Previous'),
                    onTap: _previousPage,
                    isVisible: _currentPage > 0,
                  ),

                  // Indicators
                  Row(
                    children: List.generate(
                      _pages.length,
                      (index) => _buildIndicator(index == _currentPage),
                    ),
                  ),

                  // Next/Forward Button
                  _buildNavButton(
                    icon: Icons.chevron_right,
                    tooltip: _currentPage < _pages.length - 1
                        ? AppCopy.label('Next')
                        : AppCopy.label('Finish'),
                    onTap: _nextPage,
                    isVisible: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    required bool isVisible,
  }) {
    return IgnorePointer(
      ignoring: !isVisible,
      child: ExcludeSemantics(
        excluding: !isVisible,
        child: AnimatedOpacity(
          opacity: isVisible ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 200),
          child: SizedBox(
            width: 56,
            height: 56,
            child: IconButton(
              onPressed: isVisible ? onTap : null,
              tooltip: tooltip,
              style: IconButton.styleFrom(
                backgroundColor: const Color(0xFF1E1E5E),
                foregroundColor: Colors.white,
                shape: const CircleBorder(),
              ),
              icon: Icon(icon, size: 32),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIndicator(bool isActive) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(horizontal: 4),
      height: 4,
      width: isActive ? 24 : 12,
      decoration: BoxDecoration(
        color: isActive
            ? const Color(0xFF1E1E5E)
            : const Color(0xFF1E1E5E).withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

class OnboardingContent extends StatelessWidget {
  final OnboardingData data;

  const OnboardingContent({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final imageHeight = (constraints.maxHeight * 0.45).clamp(120.0, 320.0);
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 40.0, vertical: 12.0),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - 24).clamp(
                0.0,
                double.infinity,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                PropertyImage(
                  data.image,
                  height: imageHeight,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 32),
                Text(
                  data.title,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: Colors.black,
                  ).withIndicFallback(),
                ),
                const SizedBox(height: 16),
                Text(
                  data.description,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    color: Colors.black54,
                    height: 1.5,
                  ).withIndicFallback(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class OnboardingData {
  final String title;
  final String description;
  final String image;

  OnboardingData({
    required this.title,
    required this.description,
    required this.image,
  });
}
