// lib/widgets/filter_chips.dart

import 'package:flutter/material.dart';
import '../models/todo_model.dart';
import '../services/todo_provider.dart';

class FilterChipsWidget extends StatelessWidget {
  final TodoProvider provider;

  const FilterChipsWidget({super.key, required this.provider});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          // Status filters
          _StatusChip(
            label: 'Tất cả',
            icon: Icons.apps_rounded,
            isSelected: provider.currentFilter == FilterType.all,
            onTap: () => provider.setFilter(FilterType.all),
          ),
          const SizedBox(width: 8),
          _StatusChip(
            label: 'Đang làm',
            icon: Icons.pending_actions_rounded,
            isSelected: provider.currentFilter == FilterType.pending,
            onTap: () => provider.setFilter(FilterType.pending),
          ),
          const SizedBox(width: 8),
          _StatusChip(
            label: 'Hoàn thành',
            icon: Icons.check_circle_rounded,
            isSelected: provider.currentFilter == FilterType.completed,
            onTap: () => provider.setFilter(FilterType.completed),
          ),

          const SizedBox(width: 16),
          Container(
            width: 1,
            height: 24,
            color: const Color(0xFFE8E7F0),
          ),
          const SizedBox(width: 16),

          // Category filters
          _CategoryChip(
            label: 'Tất cả',
            isSelected: provider.selectedCategory == null,
            onTap: () => provider.setCategory(null),
          ),
          ...TodoCategory.values.map((c) {
            return Padding(
              padding: const EdgeInsets.only(left: 8),
              child: _CategoryChip(
                label: '${c.emoji} ${c.label}',
                isSelected: provider.selectedCategory == c,
                onTap: () => provider.setCategory(
                  provider.selectedCategory == c ? null : c,
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _StatusChip({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF6C63FF) : Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF6C63FF)
                : const Color(0xFFE8E7F0),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: isSelected ? Colors.white : const Color(0xFF8C8AB0),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight:
                    isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? Colors.white : const Color(0xFF6B6892),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF6C63FF).withOpacity(0.1)
              : Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF6C63FF)
                : const Color(0xFFE8E7F0),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected
                ? const Color(0xFF6C63FF)
                : const Color(0xFF6B6892),
          ),
        ),
      ),
    );
  }
}
