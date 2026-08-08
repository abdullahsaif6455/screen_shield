import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_dimens.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/adaptive_page_body.dart';
import '../../../../core/widgets/primary_action_button.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/selection_card.dart';
import '../providers/peep_state.dart';
import 'app_selector_screen.dart';

class PeepProtectionScreen extends StatefulWidget {
  const PeepProtectionScreen({super.key});

  @override
  State<PeepProtectionScreen> createState() => _PeepProtectionScreenState();
}

class _PeepProtectionScreenState extends State<PeepProtectionScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PeepState>().checkAccessibilityStatus();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final peepState = context.read<PeepState>();
      peepState.checkAccessibilityStatus().then((_) {
        // If they just turned it on, automatically switch them to Ultra Mode!
        if (peepState.isAccessibilityEnabled && !peepState.useUltraMode) {
          peepState.setUseUltraMode(true);
        }
      });
    }
  }

  void _showProminentDisclosureDialog(BuildContext context, PeepState state) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        final colors = dialogContext.colors;
        final semantics = dialogContext.semantics;
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.shield_rounded, color: colors.primary, size: 26),
              const SizedBox(width: AppSpacing.xs),
              const Expanded(child: Text('Ultra Protection')),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'To achieve 98% pitch-black darkness while keeping touch '
                  'controls active, Screen Shield needs the Accessibility '
                  'permission.',
                  style: dialogContext.text.bodyMedium?.copyWith(
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'YOUR PRIVACY IS GUARANTEED',
                  style: dialogContext.text.labelSmall?.copyWith(
                    color: semantics.success,
                    letterSpacing: 1.1,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'This permission is used strictly to render the visual '
                  'filter. Screen Shield does not monitor, collect, store, or '
                  'transmit your data or screen content.',
                  style: dialogContext.text.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(0, 44),
                textStyle: dialogContext.text.labelLarge,
              ),
              onPressed: () {
                Navigator.pop(dialogContext);
                state.openAccessibilitySettings();
              },
              child: const Text('Enable in Settings'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Peep Protection')),
      body: Consumer<PeepState>(
        builder: (context, state, child) {
          return AdaptivePageBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeader('Protection Power'),
                const SizedBox(height: AppSpacing.md),
                _buildModeSelector(context, state),

                const SizedBox(height: AppSpacing.section),

                const SectionHeader('Protection Scope'),
                const SizedBox(height: AppSpacing.md),
                SelectionCard(
                  title: 'Entire Phone',
                  subtitle: 'Keep privacy filter on globally',
                  icon: Icons.phone_android,
                  selected: state.scope == PeepScope.entirePhone,
                  onTap: () => state.setScope(PeepScope.entirePhone),
                ),
                const SizedBox(height: AppSpacing.sm),
                SelectionCard(
                  title: 'Specific Apps Only',
                  subtitle: 'Auto-activate when selected apps open',
                  icon: Icons.apps,
                  selected: state.scope == PeepScope.specificApps,
                  onTap: () => state.setScope(PeepScope.specificApps),
                ),
                if (state.scope == PeepScope.specificApps) ...[
                  const SizedBox(height: AppSpacing.sm),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AppSelectorScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.add_moderator),
                    label: Text(
                      'Select Target Apps '
                      '(${state.selectedAppPackages.length} selected)',
                    ),
                  ),
                ],

                const SizedBox(height: AppSpacing.section),

                const SectionHeader('Shield Style'),
                const SizedBox(height: AppSpacing.md),
                SelectionCard(
                  title: 'Full Screen Shield',
                  subtitle: 'Static privacy layer over the entire display',
                  icon: Icons.fullscreen,
                  selected: !state.isInteractive,
                  onTap: () => state.setInteractive(false),
                ),
                const SizedBox(height: AppSpacing.sm),
                SelectionCard(
                  title: 'Interactive Shade',
                  subtitle: 'Resizable window you can tap through',
                  icon: Icons.layers,
                  selected: state.isInteractive,
                  onTap: () => state.setInteractive(true),
                ),

                const SizedBox(height: AppSpacing.section),

                const SectionHeader('Filter Darkness'),
                const SizedBox(height: AppSpacing.md),
                _buildDarknessCard(context, state),

                const SizedBox(height: AppSpacing.xxxl),

                PrimaryActionButton(
                  label: state.isServiceRunning
                      ? 'Stop Peep Shield'
                      : 'Start Peep Shield',
                  active: state.isServiceRunning,
                  onPressed: () => state.toggleService(),
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildModeSelector(BuildContext context, PeepState state) {
    return Column(
      children: [
        SelectionCard(
          title: 'Standard Mode',
          subtitle: 'Basic ~85% darkness limit. No extra setup.',
          icon: Icons.security,
          selected: !state.useUltraMode,
          onTap: () => state.setUseUltraMode(false),
        ),
        const SizedBox(height: AppSpacing.sm),
        SelectionCard(
          title: 'Ultra Mode (98% Black)',
          subtitle: 'Bypass Android limits for true pitch-black pass-through.',
          icon: Icons.shield,
          selected: state.useUltraMode,
          onTap: () {
            if (state.isAccessibilityEnabled) {
              state.setUseUltraMode(true);
            } else {
              _showProminentDisclosureDialog(context, state);
            }
          },
        ),
      ],
    );
  }

  Widget _buildDarknessCard(BuildContext context, PeepState state) {
    final colors = context.colors;
    final semantics = context.semantics;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.card),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: semantics.border),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Opacity Level', style: context.text.titleSmall),
              Text(
                '${(state.opacity * 100).toInt()}%',
                style: context.text.titleMedium?.copyWith(
                  color: colors.primary,
                ),
              ),
            ],
          ),
          Slider(
            value: state.opacity,
            min: 0.15,
            max: 0.95,
            onChanged: (value) => state.updateOpacity(value),
          ),
          if (!state.useUltraMode)
            Text(
              'Standard Mode is mathematically capped at 85% by Android.',
              style: context.text.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
        ],
      ),
    );
  }
}
