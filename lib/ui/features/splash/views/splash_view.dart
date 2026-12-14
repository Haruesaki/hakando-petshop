import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../../../app/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../view_models/splash_view_model.dart';
import '../widgets/splash_decor_background.dart';
import '../widgets/splash_loading_indicator.dart';
import '../widgets/splash_logo_stage.dart';

/// Layar 01 - Splash Screen saat startup aplikasi petshop Hakando.
/// Tampil sejak Frame 0 dan langsung memverifikasi token ke backend.
class SplashView extends StatefulWidget {
  const SplashView({
    super.key,
    this.viewModel,
    this.outroDuration = Duration.zero,
    this.transitionDuration = const Duration(milliseconds: 360),
  });

  /// Opsional untuk injeksi pada pengujian widget.
  final SplashViewModel? viewModel;
  final Duration outroDuration;
  final Duration transitionDuration;

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> with TickerProviderStateMixin {
  late final SplashViewModel _viewModel;
  late final bool _ownsViewModel;
  late final AnimationController _entranceController;
  late final AnimationController _ambientController;
  late final AnimationController _outroController;

  late final Animation<double> _outroFade;
  late final Animation<double> _outroScale;

  bool _started = false;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ?? SplashViewModel();

    // Mulai verifikasi backend seketika tanpa menunggu animasi selesai.
    _viewModel.beginBackendVerification();

    _entranceController = AnimationController(
      vsync: this,
      duration: _viewModel.minimumDuration,
    );
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _outroController = AnimationController(
      vsync: this,
      duration: widget.outroDuration,
    );

    final outroCurve = CurvedAnimation(
      parent: _outroController,
      curve: Curves.easeOutCubic,
    );
    _outroFade = Tween<double>(begin: 1.0, end: 0.0).animate(outroCurve);
    _outroScale = Tween<double>(begin: 1.0, end: 0.97).animate(outroCurve);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_started) {
      if (reduceMotion) {
        _entranceController.value = 1.0;
        _ambientController.stop();
        _ambientController.value = 0.0;
      }
      return;
    }
    _started = true;

    if (reduceMotion) {
      _entranceController.value = 1.0;
      _ambientController.value = 0.0;
    }

    _startStartupFlow(reduceMotion: reduceMotion);
  }

  Object? _buildRouteArguments(String nextRoute, {required bool reduceMotion}) {
    final session = _viewModel.sessionResult;
    final effectiveDuration =
        reduceMotion ? Duration.zero : widget.transitionDuration;
    if (nextRoute == AppRoutes.adminHome) {
      return AdminHomeRouteArguments(
        fromSplash: true,
        transitionDuration: effectiveDuration,
      );
    }
    if (nextRoute == AppRoutes.home) {
      return HomeRouteArguments(
        fromSplash: true,
        transitionDuration: effectiveDuration,
      );
    }
    if (nextRoute == AppRoutes.profile) {
      return ProfileRouteArguments(
        initialProfile: session?.profile,
        isOffline: session?.isOffline ?? false,
        isVerifiedOnline: session?.isOnlineVerified ?? false,
        statusMessage: session?.message,
        fromSplash: true,
        transitionDuration: effectiveDuration,
      );
    }
    if (nextRoute == AppRoutes.login) {
      return LoginRouteArguments(
        noticeMessage: session?.message,
        fromSplash: true,
        transitionDuration: effectiveDuration,
      );
    }
    return null;
  }

  Future<void> _waitForFirstPaintedFrame() async {
    final completer = Completer<void>();
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!completer.isCompleted) {
        completer.complete();
      }
    });
    await completer.future;
  }

  Future<void> _startStartupFlow({required bool reduceMotion}) async {
    unawaited(
      precacheImage(
        const AssetImage('assets/images/logo_hakando.png'),
        context,
      ).catchError((_) {}),
    );

    // Tunggu Frame 0 benar-benar tergambar sebelum menghitung durasi tampil minimum.
    await _waitForFirstPaintedFrame();
    if (!mounted || _hasNavigated) return;

    if (!reduceMotion) {
      _entranceController.forward();
      _ambientController.repeat();
    }

    final nextRoute = await _viewModel.resolveNextRoute();
    if (!mounted || _hasNavigated) return;

    if (!reduceMotion && widget.outroDuration > Duration.zero) {
      try {
        await _outroController.forward().orCancel;
      } on TickerCanceled {
        return;
      }
      if (!mounted || _hasNavigated) return;
    }

    _hasNavigated = true;
    _ambientController.stop();

    final routeArgs = _buildRouteArguments(
      nextRoute,
      reduceMotion: reduceMotion,
    );
    Navigator.of(context).pushReplacementNamed(
      nextRoute,
      arguments: routeArgs,
    );
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _ambientController.dispose();
    _outroController.dispose();
    if (_ownsViewModel) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: AppColors.canvas,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: AppColors.canvas,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        body: FadeTransition(
          opacity: _outroFade,
          child: ScaleTransition(
            scale: _outroScale,
            child: Stack(
              fit: StackFit.expand,
              children: [
                SplashDecorBackground(
                  entranceAnimation: _entranceController,
                  ambientAnimation: _ambientController,
                ),
                SafeArea(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.screenHorizontal,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: IntrinsicHeight(
                            child: ListenableBuilder(
                              listenable: _viewModel,
                              builder: (context, _) {
                                return Column(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const SizedBox(height: AppSpacing.xl),
                                    SplashLogoStage(
                                      entranceAnimation: _entranceController,
                                      ambientAnimation: _ambientController,
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        top: AppSpacing.lg,
                                        bottom: AppSpacing.xl,
                                      ),
                                      child: SplashLoadingIndicator(
                                        entranceAnimation: _entranceController,
                                        ambientAnimation: _ambientController,
                                        statusText: _viewModel.statusMessage,
                                        isResolving: _viewModel.isResolving,
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}