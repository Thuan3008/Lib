// lib/widgets/todo_card.dart

import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:intl/intl.dart';
import '../models/todo_model.dart';

class TodoCard extends StatelessWidget {
  final Todo todo;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final VoidCallback onEdit;

  const TodoCard({
    super.key,
    required this.todo,
    required this.onToggle,
    required this.onDelete,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final priorityColor = Color(todo.priority.colorValue);
    final now = DateTime.now();
    final isOverdue = todo.dueDate != null &&
        todo.dueDate!.isBefore(now) &&
        !todo.isCompleted;

    // Trạng thái của scheduledTime
    final hasSchedule = todo.scheduledTime != null && !todo.isCompleted;
    final scheduleIsSoon = hasSchedule &&
        todo.scheduledTime!.isAfter(now) &&
        todo.scheduledTime!.difference(now).inMinutes <= 60;
    final scheduleIsPast =
        hasSchedule && todo.scheduledTime!.isBefore(now);

    return Slidable(
      key: ValueKey(todo.id),
      startActionPane: ActionPane(
        motion: const DrawerMotion(),
        extentRatio: 0.25,
        children: [
          SlidableAction(
            onPressed: (_) => onEdit(),
            backgroundColor: const Color(0xFF6C63FF),
            foregroundColor: Colors.white,
            icon: Icons.edit_rounded,
            label: 'Sửa',
            borderRadius:
                const BorderRadius.horizontal(left: Radius.circular(16)),
          ),
        ],
      ),
      endActionPane: ActionPane(
        motion: const DrawerMotion(),
        extentRatio: 0.25,
        children: [
          SlidableAction(
            onPressed: (_) => onDelete(),
            backgroundColor: Colors.red,
            foregroundColor: Colors.white,
            icon: Icons.delete_rounded,
            label: 'Xóa',
            borderRadius:
                const BorderRadius.horizontal(right: Radius.circular(16)),
          ),
        ],
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        decoration: BoxDecoration(
          color:
              todo.isCompleted ? Colors.white.withOpacity(0.6) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isOverdue
                ? Colors.red.withOpacity(0.3)
                : scheduleIsSoon
                    ? Colors.orange.withOpacity(0.5)
                    : todo.isCompleted
                        ? const Color(0xFFE8E7F0)
                        : priorityColor.withOpacity(0.2),
            width: scheduleIsSoon ? 2 : 1.5,
          ),
          boxShadow: todo.isCompleted
              ? []
              : [
                  BoxShadow(
                    color: scheduleIsSoon
                        ? Colors.orange.withOpacity(0.15)
                        : priorityColor.withOpacity(0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: InkWell(
          onTap: onEdit,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Priority indicator bar
                Container(
                  width: 4,
                  height: 60,
                  decoration: BoxDecoration(
                    color: todo.isCompleted
                        ? const Color(0xFFE8E7F0)
                        : priorityColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 12),

                // Checkbox
                GestureDetector(
                  onTap: onToggle,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 26,
                    height: 26,
                    margin: const EdgeInsets.only(top: 2),
                    decoration: BoxDecoration(
                      color: todo.isCompleted
                          ? const Color(0xFF6C63FF)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: todo.isCompleted
                            ? const Color(0xFF6C63FF)
                            : const Color(0xFFB0AECF),
                        width: 2,
                      ),
                    ),
                    child: todo.isCompleted
                        ? const Icon(Icons.check_rounded,
                            size: 16, color: Colors.white)
                        : null,
                  ),
                ),
                const SizedBox(width: 12),

                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title row (title + schedule icon)
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              todo.title,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: todo.isCompleted
                                    ? const Color(0xFFB0AECF)
                                    : const Color(0xFF2D2B55),
                                decoration: todo.isCompleted
                                    ? TextDecoration.lineThrough
                                    : null,
                                decorationColor: const Color(0xFFB0AECF),
                              ),
                            ),
                          ),
                          // Notification bell icon nếu có lịch
                          if (hasSchedule && !todo.isCompleted) ...[
                            const SizedBox(width: 6),
                            Icon(
                              scheduleIsPast
                                  ? Icons.notifications_off_outlined
                                  : Icons.notifications_active_rounded,
                              size: 16,
                              color: scheduleIsPast
                                  ? Colors.grey
                                  : scheduleIsSoon
                                      ? Colors.orange
                                      : const Color(0xFF6C63FF),
                            ),
                          ],
                        ],
                      ),

                      // Description
                      if (todo.description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          todo.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: todo.isCompleted
                                ? const Color(0xFFD0CEDF)
                                : const Color(0xFF8C8AB0),
                          ),
                        ),
                      ],

                      const SizedBox(height: 8),

                      // Tags row
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          // Category badge
                          _buildBadge(
                            '${todo.category.emoji} ${todo.category.label}',
                            const Color(0xFF6C63FF).withOpacity(0.08),
                            const Color(0xFF6C63FF),
                          ),

                          // Due date
                          if (todo.dueDate != null)
                            _buildBadge(
                              '📅 ${DateFormat('dd/MM').format(todo.dueDate!)}',
                              isOverdue
                                  ? Colors.red.withOpacity(0.1)
                                  : Colors.orange.withOpacity(0.08),
                              isOverdue ? Colors.red : Colors.orange,
                            ),

                          // ── MỚI: Scheduled time badge ──────────────
                          if (hasSchedule)
                            _buildBadge(
                              scheduleIsPast
                                  ? '🕐 ${DateFormat('HH:mm dd/MM').format(todo.scheduledTime!)}'
                                  : '⏰ ${DateFormat('HH:mm dd/MM').format(todo.scheduledTime!)}',
                              scheduleIsPast
                                  ? Colors.grey.withOpacity(0.1)
                                  : scheduleIsSoon
                                      ? Colors.orange.withOpacity(0.12)
                                      : const Color(0xFF6C63FF)
                                          .withOpacity(0.08),
                              scheduleIsPast
                                  ? Colors.grey
                                  : scheduleIsSoon
                                      ? Colors.orange
                                      : const Color(0xFF6C63FF),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBadge(String text, Color bg, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }
}
