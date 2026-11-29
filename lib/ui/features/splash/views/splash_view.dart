import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../../app/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../view_models/splash_view_model.dart';
import '../widgets/splash_decor_background.dart';
import '../widgets/splash_loading_indicator.dart';
import '../widgets/splash_logo_stage.dart';

/// Layar 01 - Splash Screen saat startup aplikasi petshop Hakando.
class SplashView extends StatefulWidget {
  const SplashView({
    super.key,
    this.viewModel,
    this.outroDuration = const Duration(milliseconds: 360),
    this.transitionDuration = const Duration(milliseconds: 750),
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
  late final Animation<double> _outroBgFade;

  bool _started = false;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ?? SplashViewModel();

    _entranceController = AnimationController(
      vsync: this,
      duration: _viewModel.minimumDuration,
    );
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5200),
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
    _outroScale = Tween<double>(begin: 1.0, end: 0.96).animate(outroCurve);
    _outroBgFade = Tween<double>(begin: 1.0, end: 0.25).animate(outroCurve);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    // Pre-decode aset logo utama agar frame awal animasi tidak mengalami jank.
    unawaited(
      precacheImage(const AssetImage('assets/images/logo_hakando.png'), context),
    );

    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _entranceController.value = 1.0;
      _ambientController.value = 0.0;
    } else {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _hasNavigated) return;
        _entranceController.forward();
        _ambientController.repeat();
      });
    }

    _startStartupFlow(reduceMotion: reduceMotion);
  }

  Future<void> _startStartupFlow({required bool reduceMotion}) async {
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

    final builder = AppRoutes.routes[nextRoute];
    if (builder == null) {
      Navigator.of(context).pushReplacementNamed(nextRoute);
      return;
    }

    final effectiveDuration =
        reduceMotion ? Duration.zero : widget.transitionDuration;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        settings: RouteSettings(name: nextRoute),
        transitionDuration: effectiveDuration,
        reverseTransitionDuration: effectiveDuration,
        pageBuilder: (context, animation, secondaryAnimation) =>
            builder(context),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          if (reduceMotion) return child;
          final fadeCurve = CurvedAnimation(
            parent: animation,
            curve: const Interval(0.08, 1.0, curve: Curves.easeInOutCubic),
          );
          final motionCurve = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutQuart,
          );
          return FadeTransition(
            opacity: fadeCurve,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.025),
                end: Offset.zero,
              ).animate(motionCurve),
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.98, end: 1.0).animate(motionCurve),
                child: child,
              ),
            ),
          );
        },
      ),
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
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Stack(
        fit: StackFit.expand,
        children: [
          FadeTransition(
            opacity: _outroBgFade,
            child: SplashDecorBackground(
              entranceAnimation: _entranceController,
              ambientAnimation: _ambientController,
            ),
          ),
          SafeArea(
            child: FadeTransition(
              opacity: _outroFade,
              child: ScaleTransition(
                scale: _outroScale,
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
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
