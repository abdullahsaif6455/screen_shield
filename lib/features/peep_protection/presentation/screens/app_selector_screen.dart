import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_dimens.dart';
import '../../../../core/theme/app_theme.dart';
import '../providers/peep_state.dart';
import '../../domain/app_item.dart';

enum AppFilter { all, selectedOnly, unselectedOnly }

class AppSelectorScreen extends StatefulWidget {
  const AppSelectorScreen({super.key});

  @override
  State<AppSelectorScreen> createState() => _AppSelectorScreenState();
}

class _AppSelectorScreenState extends State<AppSelectorScreen> {
  List<AppItem> _filteredApps = [];
  List<String> _selectedPackages = [];
  AppFilter _currentFilter = AppFilter.all;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final state = context.read<PeepState>();
    _selectedPackages = List.from(state.selectedAppPackages);
    _filteredApps = state.cachedApps;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _applyFilters() {
    final query = _searchController.text.toLowerCase().trim();
    final allApps = context.read<PeepState>().cachedApps;

    setState(() {
      _filteredApps = allApps.where((app) {
        final matchesSearch =
            query.isEmpty || app.name.toLowerCase().contains(query);
        final isSelected = _selectedPackages.contains(app.packageName);

        bool matchesFilter = true;
        if (_currentFilter == AppFilter.selectedOnly) {
          matchesFilter = isSelected;
        } else if (_currentFilter == AppFilter.unselectedOnly) {
          matchesFilter = !isSelected;
        }

        return matchesSearch && matchesFilter;
      }).toList();
    });
  }

  void _toggleAppSelection(String packageName, bool isSelected) {
    setState(() {
      if (isSelected) {
        _selectedPackages.add(packageName);
      } else {
        _selectedPackages.remove(packageName);
      }
    });
    context.read<PeepState>().saveSelectedApps(_selectedPackages);
    _applyFilters();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PeepState>();
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Show on selected apps'),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppBreakpoints.maxContentWidth,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Choose apps where you want the privacy display. When these '
                    'apps are opened, the filter turns on automatically.',
                    style: context.text.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // Search field
                  TextField(
                    controller: _searchController,
                    onChanged: (_) => _applyFilters(),
                    textInputAction: TextInputAction.search,
                    decoration: const InputDecoration(
                      hintText: 'Search apps',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // Header + filter
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _filterHeading,
                        style: context.text.titleMedium,
                      ),
                      _FilterMenu(
                        current: _currentFilter,
                        onSelected: (filter) {
                          setState(() => _currentFilter = filter);
                          _applyFilters();
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),

                  Expanded(
                    child: _buildList(context, state),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String get _filterHeading {
    switch (_currentFilter) {
      case AppFilter.selectedOnly:
        return 'Selected apps';
      case AppFilter.unselectedOnly:
        return 'Unselected apps';
      case AppFilter.all:
        return 'All apps';
    }
  }

  Widget _buildList(BuildContext context, PeepState state) {
    final colors = context.colors;

    if (!state.isAppsLoaded) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_filteredApps.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off_rounded,
                size: 40, color: colors.onSurfaceVariant),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'No apps match your search.',
              style: context.text.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      itemCount: _filteredApps.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        final app = _filteredApps[index];
        final isSelected = _selectedPackages.contains(app.packageName);
        return _AppRow(
          app: app,
          selected: isSelected,
          onChanged: (value) => _toggleAppSelection(app.packageName, value),
        );
      },
    );
  }
}

class _AppRow extends StatelessWidget {
  const _AppRow({
    required this.app,
    required this.selected,
    required this.onChanged,
  });

  final AppItem app;
  final bool selected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final semantics = context.semantics;

    return Material(
      color: colors.surface,
      borderRadius: AppRadius.lgAll,
      child: InkWell(
        borderRadius: AppRadius.lgAll,
        onTap: () => onChanged(!selected),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: AppRadius.lgAll,
            border: Border.all(
              color: selected ? colors.primary : semantics.border,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs + 2,
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: AppRadius.smAll,
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Image.memory(app.icon, fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    app.name,
                    style: context.text.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Switch.adaptive(
                  value: selected,
                  onChanged: onChanged,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterMenu extends StatelessWidget {
  const _FilterMenu({required this.current, required this.onSelected});

  final AppFilter current;
  final ValueChanged<AppFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final semantics = context.semantics;
    final active = current != AppFilter.all;

    final label = switch (current) {
      AppFilter.selectedOnly => 'Selected',
      AppFilter.unselectedOnly => 'Unselected',
      AppFilter.all => 'Filter',
    };

    return PopupMenuButton<AppFilter>(
      initialValue: current,
      onSelected: onSelected,
      itemBuilder: (context) => [
        _item(context, AppFilter.all, Icons.apps, 'All apps'),
        _item(context, AppFilter.selectedOnly,
            Icons.check_circle_outline, 'Selected only'),
        _item(context, AppFilter.unselectedOnly,
            Icons.radio_button_unchecked, 'Unselected only'),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: active
              ? colors.primary.withValues(alpha: 0.16)
              : colors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(
            color: active ? colors.primary : semantics.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.filter_list_rounded,
              size: 18,
              color: active ? colors.primary : colors.onSurfaceVariant,
            ),
            const SizedBox(width: AppSpacing.xxs),
            Text(
              label,
              style: context.text.labelLarge?.copyWith(
                fontSize: 13,
                color: active ? colors.primary : colors.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  PopupMenuItem<AppFilter> _item(
    BuildContext context,
    AppFilter value,
    IconData icon,
    String text,
  ) {
    final selected = current == value;
    final colors = context.colors;
    return PopupMenuItem<AppFilter>(
      value: value,
      child: Row(
        children: [
          Icon(icon,
              size: 18,
              color: selected ? colors.primary : colors.onSurfaceVariant),
          const SizedBox(width: AppSpacing.xs),
          Text(text),
        ],
      ),
    );
  }
}
