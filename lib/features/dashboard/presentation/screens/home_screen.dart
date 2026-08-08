import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_dimens.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/theme_state.dart';
import '../../../../core/widgets/adaptive_page_body.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../peep_protection/presentation/screens/peep_protection_screen.dart';
import '../../../video_saver/presentation/screens/video_saver_screen.dart';
import '../widgets/feature_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: AppSpacing.page,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.shield_rounded, color: context.colors.primary, size: 22),
            const SizedBox(width: AppSpacing.xs),
            const Text('Screen Shield'),
          ],
        ),
        actions: const [
          _ThemeToggleButton(),
          SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: AdaptivePageBody(
        maxWidth: AppBreakpoints.maxGridWidth,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _Hero(),
            const SizedBox(height: AppSpacing.xxl),
            const SectionHeader('Active Features'),
            const SizedBox(height: AppSpacing.md),
            _FeatureGrid(
              features: [
                _FeatureData(
                  title: 'Peep Protection',
                  subtitle: 'Privacy filter for chats & notes',
                  icon: Icons.visibility_off_outlined,
                  builder: () => const PeepProtectionScreen(),
                ),
                _FeatureData(
                  title: 'Video Battery Saver',
                  subtitle: 'OLED blackout for long media',
                  icon: Icons.battery_saver_outlined,
                  builder: () => const VideoSaverScreen(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Sun/moon icon in the AppBar that flips the app between light and dark.
///
/// Reflects the brightness actually on screen (so it's correct even while the
/// preference is still `ThemeMode.system`) and animates the swap.
class _ThemeToggleButton extends StatelessWidget {
  const _ThemeToggleButton();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return IconButton(
      tooltip: isDark ? 'Switch to light mode' : 'Switch to dark mode',
      onPressed: () =>
          context.read<ThemeState>().toggle(Theme.of(context).brightness),
      icon: AnimatedSwitcher(
        duration: AppDurations.base,
        transitionBuilder: (child, animation) => RotationTransition(
          turns: Tween<double>(begin: 0.6, end: 1).animate(animation),
          child: FadeTransition(opacity: animation, child: child),
        ),
        child: Icon(
          isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
          key: ValueKey(isDark),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Guard what’s on your screen.',
          style: context.text.headlineMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Dim prying eyes and save your battery — pick a tool to get started.',
          style: context.text.bodyLarge?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _FeatureData {
  const _FeatureData({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.builder,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Widget Function() builder;
}

class _FeatureGrid extends StatelessWidget {
  const _FeatureGrid({required this.features});

  final List<_FeatureData> features;

  void _open(BuildContext context, _FeatureData feature) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => feature.builder()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveLayout(
      builder: (context, width, isWide) {
        if (isWide) {
          // Two-up grid on tablets / landscape, kept equal-height.
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < features.length; i++) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: FeatureCard(
                      title: features[i].title,
                      subtitle: features[i].subtitle,
                      icon: features[i].icon,
                      layout: FeatureCardLayout.tile,
                      onTap: () => _open(context, features[i]),
                    ),
                  ),
                ],
              ],
            ),
          );
        }

        // Stacked full-width rows on compact phones.
        return Column(
          children: [
            for (var i = 0; i < features.length; i++) ...[
              if (i > 0) const SizedBox(height: AppSpacing.md),
              FeatureCard(
                title: features[i].title,
                subtitle: features[i].subtitle,
                icon: features[i].icon,
                onTap: () => _open(context, features[i]),
              ),
            ],
          ],
        );
      },
    );
  }
}
