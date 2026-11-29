import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1200), _openWorkspace);
  }

  void _openWorkspace() {
    _timer?.cancel();
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.go('/app');
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.softCanvasGradient),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _openWorkspace,
          child: const Center(
            child: Text(
              'Teamly',
              style: TextStyle(
                fontSize: 38,
                fontWeight: FontWeight.w800,
                color: AppTheme.ink,
                letterSpacing: -1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
