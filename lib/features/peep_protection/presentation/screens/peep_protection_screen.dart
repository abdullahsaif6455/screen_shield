import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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
        return AlertDialog(
          backgroundColor: const Color(0xFF1E1E1E),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Colors.amber, width: 1.5),
          ),
          title: const Row(
            children: [
              Icon(Icons.shield, color: Colors.amber, size: 28),
              SizedBox(width: 10),
              Text(
                'Ultra Protection',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: const SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'To achieve 98% Pitch-Black darkness while keeping touch controls active, Screen Shield requires the Accessibility Permission.',
                  style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.4),
                ),
                SizedBox(height: 16),
                Text(
                  'YOUR PRIVACY IS GUARANTEED:',
                  style: TextStyle(color: Colors.greenAccent, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.1),
                ),
                SizedBox(height: 6),
                Text(
                  'Screen Shield uses this permission STRICTLY for rendering the visual filter. We DO NOT monitor, collect, store, or transmit any of your personal data or screen content.',
                  style: TextStyle(color: Colors.white54, fontSize: 12, height: 1.3),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('CANCEL', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                Navigator.pop(dialogContext);
                state.openAccessibilitySettings();
              },
              child: const Text('ENABLE IN SETTINGS', style: TextStyle(fontWeight: FontWeight.bold)),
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
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                const Text(
                  'PROTECTION POWER',
                  style: TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                ),
                const SizedBox(height: 16),

                // MODE SELECTOR: Standard vs Ultra
                _buildModeSelector(context, state),

                const SizedBox(height: 32),

                const Text(
                  'PROTECTION SCOPE',
                  style: TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                ),
                const SizedBox(height: 16),

                _buildScopeCard(
                  title: 'Entire Phone',
                  subtitle: 'Keep privacy filter on globally',
                  icon: Icons.phone_android,
                  isSelected: state.scope == PeepScope.entirePhone,
                  onTap: () => state.setScope(PeepScope.entirePhone),
                ),
                const SizedBox(height: 12),
                _buildScopeCard(
                  title: 'Specific Apps Only',
                  subtitle: 'Auto-activate when selected apps open',
                  icon: Icons.apps,
                  isSelected: state.scope == PeepScope.specificApps,
                  onTap: () => state.setScope(PeepScope.specificApps),
                ),

                if (state.scope == PeepScope.specificApps) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(context, MaterialPageRoute(builder: (context) => const AppSelectorScreen()));
                    },
                    icon: const Icon(Icons.add_moderator, color: Colors.amber),
                    label: Text(
                      'Select Target Apps (${state.selectedAppPackages.length} selected)',
                      style: const TextStyle(color: Colors.amber),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.amber),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                    ),
                  ),
                ],

                const SizedBox(height: 32),

                const Text(
                  'SHIELD STYLE',
                  style: TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                ),
                const SizedBox(height: 16),

                _buildScopeCard(
                  title: 'Full Screen Shield',
                  subtitle: 'Static privacy layer over the entire display',
                  icon: Icons.fullscreen,
                  isSelected: !state.isInteractive,
                  onTap: () => state.setInteractive(false),
                ),
                const SizedBox(height: 12),
                _buildScopeCard(
                  title: 'Interactive Shade',
                  subtitle: 'Resizable window you can tap through',
                  icon: Icons.layers,
                  isSelected: state.isInteractive,
                  onTap: () => state.setInteractive(true),
                ),

                const SizedBox(height: 32),

                const Text(
                  'FILTER DARKNESS',
                  style: TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                ),
                const SizedBox(height: 12),

                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1E1E),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Opacity Level', style: TextStyle(color: Colors.white, fontSize: 16)),
                          Text(
                            '${(state.opacity * 100).toInt()}%',
                            style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ],
                      ),
                      Slider(
                        value: state.opacity,
                        min: 0.15,
                        max: 0.95,
                        activeColor: Colors.amber,
                        inactiveColor: Colors.grey.shade800,
                        onChanged: (value) => state.updateOpacity(value),
                      ),
                      if (!state.useUltraMode)
                        const Padding(
                          padding: EdgeInsets.only(top: 8.0),
                          child: Text(
                            'Standard Mode is mathematically capped at 85% by Android.',
                            style: TextStyle(color: Colors.white54, fontSize: 11),
                            textAlign: TextAlign.center,
                          ),
                        ),
                    ],
                  ),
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
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 0,
                    ),
                    onPressed: () => state.toggleService(),
                    child: Text(
                      state.isServiceRunning ? 'STOP PEEP SHIELD' : 'START PEEP SHIELD',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.0),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // --- NEW: EXPLICIT MODE SELECTOR ---
  Widget _buildModeSelector(BuildContext context, PeepState state) {
    return Column(
      children: [
        _buildScopeCard(
          title: 'Standard Mode',
          subtitle: 'Basic ~85% darkness limit. No extra setup.',
          icon: Icons.security,
          isSelected: !state.useUltraMode,
          onTap: () => state.setUseUltraMode(false),
        ),
        const SizedBox(height: 12),
        _buildScopeCard(
          title: 'Ultra Mode (98% Black)',
          subtitle: 'Bypass Android limits for true pitch-black pass-through.',
          icon: Icons.shield,
          isSelected: state.useUltraMode,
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

  Widget _buildScopeCard({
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
            Icon(icon, color: isSelected ? Colors.amber : Colors.grey, size: 28),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(color: isSelected ? Colors.amber : Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                ],
              ),
            ),
            if (isSelected) const Icon(Icons.check_circle, color: Colors.amber),
          ],
        ),
      ),
    );
  }
}