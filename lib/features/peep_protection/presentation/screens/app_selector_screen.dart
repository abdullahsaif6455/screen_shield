import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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
        final matchesSearch = query.isEmpty || app.name.toLowerCase().contains(query);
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

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8F9FA),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Show on selected apps',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 20),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Choose apps where you want to use privacy display. When these apps are used, privacy display will be auto enabled.',
              style: TextStyle(color: Colors.grey, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 20),

            // Search Bar
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => _applyFilters(),
                style: const TextStyle(color: Colors.black87),
                decoration: const InputDecoration(
                  hintText: 'Search Here',
                  hintStyle: TextStyle(color: Colors.grey, fontSize: 15),
                  prefixIcon: Icon(Icons.search, color: Colors.grey, size: 24),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Header & Functional Filter Menu
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('All Apps', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 18)),
                PopupMenuButton<AppFilter>(
                  initialValue: _currentFilter,
                  onSelected: (AppFilter filter) {
                    setState(() {
                      _currentFilter = filter;
                    });
                    _applyFilters();
                  },
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  color: Colors.white,
                  elevation: 4,
                  itemBuilder: (BuildContext context) => <PopupMenuEntry<AppFilter>>[
                    const PopupMenuItem<AppFilter>(
                      value: AppFilter.all,
                      child: Row(
                        children: [
                          Icon(Icons.apps, size: 18, color: Colors.black87),
                          SizedBox(width: 8),
                          Text('All Apps', style: TextStyle(color: Colors.black87)),
                        ],
                      ),
                    ),
                    const PopupMenuItem<AppFilter>(
                      value: AppFilter.selectedOnly,
                      child: Row(
                        children: [
                          Icon(Icons.check_circle_outline, size: 18, color: Colors.amber),
                          SizedBox(width: 8),
                          Text('Selected Only', style: TextStyle(color: Colors.black87)),
                        ],
                      ),
                    ),
                    const PopupMenuItem<AppFilter>(
                      value: AppFilter.unselectedOnly,
                      child: Row(
                        children: [
                          Icon(Icons.radio_button_unchecked, size: 18, color: Colors.grey),
                          SizedBox(width: 8),
                          Text('Unselected Only', style: TextStyle(color: Colors.black87)),
                        ],
                      ),
                    ),
                  ],
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: _currentFilter != AppFilter.all ? Colors.amber.withOpacity(0.2) : Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(20),
                      border: _currentFilter != AppFilter.all ? Border.all(color: Colors.amber) : null,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.filter_list,
                          size: 16,
                          color: _currentFilter != AppFilter.all ? Colors.amber.shade900 : Colors.black87,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _currentFilter == AppFilter.selectedOnly
                              ? 'Selected'
                              : _currentFilter == AppFilter.unselectedOnly
                              ? 'Unselected'
                              : 'Filter',
                          style: TextStyle(
                            color: _currentFilter != AppFilter.all ? Colors.amber.shade900 : Colors.black87,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // App List
            Expanded(
              child: !state.isAppsLoaded
                  ? const Center(child: CircularProgressIndicator(color: Colors.amber))
                  : _filteredApps.isEmpty
                  ? const Center(child: Text('No apps found', style: TextStyle(color: Colors.grey)))
                  : ListView.builder(
                physics: const BouncingScrollPhysics(),
                itemCount: _filteredApps.length,
                itemBuilder: (context, index) {
                  final app = _filteredApps[index];
                  final isSelected = _selectedPackages.contains(app.packageName);

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(borderRadius: BorderRadius.circular(10)),
                          clipBehavior: Clip.antiAlias,
                          child: Image.memory(app.icon, fit: BoxFit.cover),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Text(
                            app.name,
                            style: const TextStyle(color: Colors.black87, fontSize: 16, fontWeight: FontWeight.w600),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Switch.adaptive(
                          value: isSelected,
                          activeColor: Colors.amber,
                          onChanged: (bool value) => _toggleAppSelection(app.packageName, value),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}