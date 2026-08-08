import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/video_saver_state.dart';

class VideoSaverScreen extends StatelessWidget {
  const VideoSaverScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Video Battery Saver'),
      ),
      body: Consumer<VideoSaverState>(
        builder: (context, state, child) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'SCREEN BEHAVIOR',
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 16),

                // Option 1: Keep Awake
                _buildPremiumSelector(
                  title: 'Keep Screen Awake',
                  subtitle: 'Prevents phone from sleeping during long videos',
                  icon: Icons.lightbulb_outline,
                  isSelected: state.selectedMode == WakeLockMode.keepAwake,
                  onTap: () => state.setMode(WakeLockMode.keepAwake),
                ),

                const SizedBox(height: 12),

                // Option 2: Allow Sleep
                _buildPremiumSelector(
                  title: 'Allow System Sleep',
                  subtitle: 'Screen will turn off naturally based on OS settings',
                  icon: Icons.snooze,
                  isSelected: state.selectedMode == WakeLockMode.allowSleep,
                  onTap: () => state.setMode(WakeLockMode.allowSleep),
                ),

                const SizedBox(height: 32),

                // NEW HARDWARE SECTION
                const Text(
                  'HARDWARE TECHNOLOGY',
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 16),

                // Option A: OLED
                _buildPremiumSelector(
                  title: 'OLED / AMOLED',
                  subtitle: 'True black pixels are physically powered off',
                  icon: Icons.contrast,
                  isSelected: state.screenTech == ScreenTech.oled,
                  onTap: () => state.setScreenTech(ScreenTech.oled),
                ),

                const SizedBox(height: 12),

                // Option B: LCD
                _buildPremiumSelector(
                  title: 'LCD / IPS',
                  subtitle: 'Forces hardware backlight to 0% brightness',
                  icon: Icons.brightness_low,
                  isSelected: state.screenTech == ScreenTech.lcd,
                  onTap: () => state.setScreenTech(ScreenTech.lcd),
                ),

                const SizedBox(height: 40),

                // Master Start/Stop Button
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: state.isServiceRunning ? Colors.red.shade800 : Colors.amber,
                      foregroundColor: state.isServiceRunning ? Colors.white : Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                    ),
                    onPressed: () => state.toggleService(),
                    child: Text(
                      state.isServiceRunning ? 'STOP SERVICE' : 'ENABLE SAVER BUBBLE',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildPremiumSelector({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? Colors.amber.withOpacity(0.1) : const Color(0xFF1E1E1E),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? Colors.amber : Colors.white10,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.amber : Colors.grey,
              size: 28,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: isSelected ? Colors.amber : Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_circle, color: Colors.amber),
          ],
        ),
      ),
    );
  }
}