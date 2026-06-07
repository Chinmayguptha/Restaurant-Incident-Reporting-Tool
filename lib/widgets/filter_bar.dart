import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/responsive.dart';
import '../models/store.dart';
import '../services/incident_service.dart';

class FilterBar extends ConsumerWidget {
  const FilterBar({
    super.key,
    required this.stores,
    this.onSearchChanged,
  });

  final List<Store> stores;
  final ValueChanged<String>? onSearchChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filters = ref.watch(incidentFiltersProvider);
    final isMobile = Responsive.isMobile(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              decoration: const InputDecoration(
                hintText: 'Search incidents...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) {
                ref.read(incidentFiltersProvider.notifier).state =
                    filters.copyWith(searchQuery: value);
                onSearchChanged?.call(value);
              },
            ),
            const SizedBox(height: 12),
            if (isMobile) ...[
              _FilterDropdowns(filters: filters, stores: stores, ref: ref),
            ] else
              Row(
                children: [
                  Expanded(
                    child: _FilterDropdowns(
                      filters: filters,
                      stores: stores,
                      ref: ref,
                      horizontal: true,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      ref.read(incidentFiltersProvider.notifier).state =
                          const IncidentFilters();
                    },
                    icon: const Icon(Icons.clear_all, size: 18),
                    label: const Text('Clear'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _FilterDropdowns extends StatelessWidget {
  const _FilterDropdowns({
    required this.filters,
    required this.stores,
    required this.ref,
    this.horizontal = false,
  });

  final IncidentFilters filters;
  final List<Store> stores;
  final WidgetRef ref;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    final children = [
      _buildDropdown(
        label: 'Category',
        value: filters.category,
        items: AppConstants.categories,
        onChanged: (v) => ref.read(incidentFiltersProvider.notifier).state =
            filters.copyWith(
          category: v,
          clearCategory: v == null,
        ),
      ),
      _buildDropdown(
        label: 'Severity',
        value: filters.severity,
        items: AppConstants.severities,
        onChanged: (v) => ref.read(incidentFiltersProvider.notifier).state =
            filters.copyWith(
          severity: v,
          clearSeverity: v == null,
        ),
      ),
      _buildDropdown(
        label: 'Status',
        value: filters.status,
        items: AppConstants.statuses,
        onChanged: (v) => ref.read(incidentFiltersProvider.notifier).state =
            filters.copyWith(
          status: v,
          clearStatus: v == null,
        ),
      ),
      _buildDropdown(
        label: 'Store',
        value: filters.storeId,
        items: stores.map((s) => s.id).toList(),
        displayItems: stores.map((s) => s.name).toList(),
        onChanged: (v) => ref.read(incidentFiltersProvider.notifier).state =
            filters.copyWith(
          storeId: v,
          clearStore: v == null,
        ),
      ),
    ];

    if (horizontal) {
      return Row(
        children: children
            .map((c) => Expanded(child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: c,
                )))
            .toList(),
      );
    }

    return Column(
      children: children
          .map((c) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: c,
              ))
          .toList(),
    );
  }

  Widget _buildDropdown({
    required String label,
    required String? value,
    required List<String> items,
    List<String>? displayItems,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      decoration: InputDecoration(labelText: label),
      value: value,
      items: [
        const DropdownMenuItem(value: null, child: Text('All')),
        ...List.generate(
          items.length,
          (i) => DropdownMenuItem(
            value: items[i],
            child: Text(
              displayItems != null ? displayItems[i] : items[i],
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
      onChanged: onChanged,
      isExpanded: true,
    );
  }
}
