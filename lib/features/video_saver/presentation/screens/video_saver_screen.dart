import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_dimens.dart';
import '../../../../core/widgets/adaptive_page_body.dart';
import '../../../../core/widgets/primary_action_button.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/selection_card.dart';
import '../providers/video_saver_state.dart';

class VideoSaverScreen extends StatelessWidget {
  const VideoSaverScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Video Battery Saver')),
      body: Consumer<VideoSaverState>(
        builder: (context, state, child) {
          return AdaptivePageBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeader('Screen Behavior'),
                const SizedBox(height: AppSpacing.md),
                SelectionCard(
                  title: 'Keep Screen Awake',
                  subtitle: 'Prevents phone from sleeping during long videos',
                  icon: Icons.lightbulb_outline,
                  selected: state.selectedMode == WakeLockMode.keepAwake,
                  onTap: () => state.setMode(WakeLockMode.keepAwake),
                ),
                const SizedBox(height: AppSpacing.sm),
                SelectionCard(
                  title: 'Allow System Sleep',
                  subtitle: 'Screen will turn off naturally based on OS settings',
                  icon: Icons.snooze,
                  selected: state.selectedMode == WakeLockMode.allowSleep,
                  onTap: () => state.setMode(WakeLockMode.allowSleep),
                ),

                const SizedBox(height: AppSpacing.section),

                const SectionHeader('Hardware Technology'),
                const SizedBox(height: AppSpacing.md),
                SelectionCard(
                  title: 'OLED / AMOLED',
                  subtitle: 'True black pixels are physically powered off',
                  icon: Icons.contrast,
                  selected: state.screenTech == ScreenTech.oled,
                  onTap: () => state.setScreenTech(ScreenTech.oled),
                ),
                const SizedBox(height: AppSpacing.sm),
                SelectionCard(
                  title: 'LCD / IPS',
                  subtitle: 'Forces hardware backlight to 0% brightness',
                  icon: Icons.brightness_low,
                  selected: state.screenTech == ScreenTech.lcd,
                  onTap: () => state.setScreenTech(ScreenTech.lcd),
                ),

                const SizedBox(height: AppSpacing.xxxl),

                PrimaryActionButton(
                  label: state.isServiceRunning
                      ? 'Stop Service'
                      : 'Enable Saver Bubble',
                  active: state.isServiceRunning,
                  icon: state.isServiceRunning
                      ? Icons.stop_rounded
                      : Icons.battery_saver_outlined,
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
}
