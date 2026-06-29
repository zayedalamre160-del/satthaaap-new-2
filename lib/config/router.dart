import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/auth_controller.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/onboarding_screen.dart';
import '../core/enums/enums.dart';

import 'package:flutter_animate/flutter_animate.dart';
import 'package:video_player/video_player.dart';

// Shell Screens
import '../features/customer/customer_shell.dart';
import '../features/driver/driver_shell.dart';
import '../features/admin/admin_shell.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = ValueNotifier<bool>(false);

  ref.listen<AuthState>(authControllerProvider, (_, _) {
    refreshNotifier.value = !refreshNotifier.value;
  });

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authState = ref.read(authControllerProvider);
      final isLoggedIn = authState.isAuthenticated;
      final isInitialized = authState.isInitialized;
      final currentPath = state.matchedLocation;

      // إذا لم يتم التهيئة بعد، ابقى في شاشة التحميل
      if (!isInitialized) {
        if (currentPath != '/splash') {
          return '/splash';
        }
        return null;
      }

      // إذا تم التهيئة ونحن في شاشة التحميل
      if (currentPath == '/splash') {
        if (isLoggedIn) {
          if (authState.userRole == UserRole.admin) return '/admin';
          return authState.userRole == UserRole.driver
              ? '/driver'
              : '/customer';
        } else {
          return '/onboarding';
        }
      }

      // إذا لم يكن مسجل الدخول ولم نكن في صفحة الدخول
      if (!isLoggedIn &&
          currentPath != '/login' &&
          currentPath != '/onboarding') {
        return '/login';
      }

      // إذا كان مسجل الدخول وفي صفحة الدخول
      if (isLoggedIn && currentPath == '/login') {
        if (authState.userRole == UserRole.admin) return '/admin';
        return authState.userRole == UserRole.driver ? '/driver' : '/customer';
      }

      return null;
    },
    routes: [
      // Splash/Loading Screen
      GoRoute(
        path: '/splash',
        builder: (context, state) => const _SplashScreen(),
      ),

      // Onboarding Route
      GoRoute(
        path: '/onboarding',
        builder: (context, state) =>
            OnboardingScreen(onComplete: () => context.go('/login')),
      ),

      // Login Route
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),

      // Customer Shell
      GoRoute(
        path: '/customer',
        builder: (context, state) => const CustomerShell(),
      ),

      // Driver Shell
      GoRoute(
        path: '/driver',
        builder: (context, state) => const DriverShell(),
      ),

      // Admin Shell
      GoRoute(path: '/admin', builder: (context, state) => const AdminShell()),
    ],
  );
});

/// شاشة التحميل الأولية (Splash Screen) - ديسكافري
class _SplashScreen extends StatefulWidget {
  const _SplashScreen();

  @override
  State<_SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<_SplashScreen> {
  static const List<String> _phrases = [
    'نصلك أينما كنت 🚛',
    'سرعة • أمان • احترافية',
    'خدمة إنقاذ على مدار الساعة ⏰',
    'ثقة عملائنا هي نجاحنا ⭐',
  ];

  int _currentPhrase = 0;
  bool _showPhrase = false;
  late final Timer _phraseTimer;
  VideoPlayerController? _videoController;
  bool _isVideoInitialized = false;

  @override
  void initState() {
    super.initState();

    // تهيئة مشغل الفيديو
    _videoController = VideoPlayerController.asset('assets/videos/splash.mp4')
      ..initialize()
          .then((_) {
            // بمجرد انتهاء التهيئة بنجاح
            if (mounted) {
              setState(() {
                _isVideoInitialized = true;
              });
              _videoController!.setLooping(true);
              _videoController!.play();
            }
          })
          .catchError((error) {
            // في حال عدم وجود الفيديو أو حدوث خطأ، نعرض واجهة بديلة
            debugPrint('⚠️ فشل في تحميل فيديو السبلاش: $error');
          });

    // بدء ظهور أول عبارة بعد ثانية واحدة
    Future.delayed(const Duration(milliseconds: 1000), () {
      if (mounted) setState(() => _showPhrase = true);
    });
    // تغيير العبارة كل 1.5 ثانية
    _phraseTimer = Timer.periodic(const Duration(milliseconds: 1500), (_) {
      if (mounted) {
        setState(() => _showPhrase = false);
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) {
            setState(() {
              _currentPhrase = (_currentPhrase + 1) % _phrases.length;
              _showPhrase = true;
            });
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _phraseTimer.cancel();
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // مشغل الفيديو كخلفية
          if (_isVideoInitialized && _videoController != null)
            SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _videoController!.value.size.width,
                  height: _videoController!.value.size.height,
                  child: VideoPlayer(_videoController!),
                ),
              ),
            )
          else
            // صورة الخلفية الافتراضية إذا لم يعمل الفيديو
            Image.asset(
              'assets/images/splash_bg.jpg',
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
            ),
          // تدرج سفلي خفيف فقط لوضوح العبارات
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 200,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.7),
                  ],
                ),
              ),
            ),
          ),
          // العبارات المتحركة + مؤشر التحميل في الأسفل
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 30),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // العبارة المتحركة
                    AnimatedOpacity(
                      opacity: _showPhrase ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.easeInOut,
                      child: AnimatedSlide(
                        offset: _showPhrase
                            ? Offset.zero
                            : const Offset(0, 0.3),
                        duration: const Duration(milliseconds: 400),
                        curve: Curves.easeOut,
                        child: Text(
                          _phrases[_currentPhrase],
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 16,
                            fontFamily: 'Tajawal',
                            fontWeight: FontWeight.w500,
                            color: Colors.white,
                            letterSpacing: 0.5,
                            shadows: [
                              Shadow(color: Colors.black54, blurRadius: 8),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    // خط فاصل ذهبي
                    Container(
                      width: 40,
                      height: 1.5,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.transparent,
                            const Color(0xFFc9a96e).withValues(alpha: 0.8),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ).animate().fadeIn(delay: 800.ms).scaleX(begin: 0.0),
                    const SizedBox(height: 16),
                    // مؤشر التحميل
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white30,
                        strokeWidth: 1.5,
                      ),
                    ).animate().fade(delay: 600.ms),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
