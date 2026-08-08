import 'package:flutter/material.dart';
import '../../../../core/constants/app_dimens.dart';
import '../../../../core/theme/app_theme.dart';

/// A tappable feature entry on the dashboard.
///
/// Designed to work both as a full-width row (compact phones) and as a cell in
/// a two-up grid (tablets / landscape) — [layout] switches the internal
/// arrangement so the same widget reads well either way.
enum FeatureCardLayout { row, tile }

class FeatureCard extends StatelessWidget {
  const FeatureCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
    this.layout = FeatureCardLayout.row,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;
  final FeatureCardLayout layout;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final semantics = context.semantics;

    return Semantics(
      button: true,
      label: title,
      hint: subtitle,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: AppRadius.xlAll,
          border: Border.all(color: semantics.border),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.xlAll,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: layout == FeatureCardLayout.row
                  ? _rowContent(context)
                  : _tileContent(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _iconBadge(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.14),
        borderRadius: AppRadius.mdAll,
      ),
      child: Icon(icon, color: colors.primary, size: 28),
    );
  }

  Widget _rowContent(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        _iconBadge(context),
        const SizedBox(width: AppSpacing.lg),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: context.text.titleLarge),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                subtitle,
                style: context.text.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Icon(Icons.arrow_forward_ios_rounded,
            color: colors.onSurfaceVariant, size: 16),
      ],
    );
  }

  Widget _tileContent(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _iconBadge(context),
            Icon(Icons.arrow_forward_ios_rounded,
                color: colors.onSurfaceVariant, size: 16),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(title, style: context.text.titleLarge),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          subtitle,
          style: context.text.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
