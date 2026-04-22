// lib/models/todo_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';

enum TodoPriority { low, medium, high }

enum TodoCategory { work, personal, shopping, health, other }

class Todo {
  final String id;
  final String title;
  final String description;
  bool isCompleted;
  final TodoPriority priority;
  final TodoCategory category;
  final DateTime createdAt;
  DateTime? dueDate;
  DateTime? scheduledTime;
  final String? userId;
  final String? imageUrl; 

  Todo({
    required this.id,
    required this.title,
    this.description = '',
    this.isCompleted = false,
    this.priority = TodoPriority.medium,
    this.category = TodoCategory.personal,
    required this.createdAt,
    this.dueDate,
    this.scheduledTime,
    this.userId,
    this.imageUrl, 
  });

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'description': description,
      'isCompleted': isCompleted,
      'priority': priority.name,
      'category': category.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'dueDate': dueDate != null ? Timestamp.fromDate(dueDate!) : null,
      'scheduledTime': scheduledTime != null ? Timestamp.fromDate(scheduledTime!) : null,
      'userId': userId,
      'imageUrl': imageUrl, 
    };
  }

  factory Todo.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Todo(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      isCompleted: data['isCompleted'] ?? false,
      priority: TodoPriority.values.firstWhere(
        (e) => e.name == data['priority'],
        orElse: () => TodoPriority.medium,
      ),
      category: TodoCategory.values.firstWhere(
        (e) => e.name == data['category'],
        orElse: () => TodoCategory.personal,
      ),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      dueDate: data['dueDate'] != null ? (data['dueDate'] as Timestamp).toDate() : null,
      scheduledTime: data['scheduledTime'] != null ? (data['scheduledTime'] as Timestamp).toDate() : null,
      userId: data['userId'],
      imageUrl: data['imageUrl'], 
    );
  }

  Todo copyWith({
    String? id,
    String? title,
    String? description,
    bool? isCompleted,
    TodoPriority? priority,
    TodoCategory? category,
    DateTime? createdAt,
    DateTime? dueDate,
    DateTime? scheduledTime,
    bool clearScheduledTime = false,
    String? userId,
    String? imageUrl, 
  }) {
    return Todo(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      isCompleted: isCompleted ?? this.isCompleted,
      priority: priority ?? this.priority,
      category: category ?? this.category,
      createdAt: createdAt ?? this.createdAt,
      dueDate: dueDate ?? this.dueDate,
      scheduledTime: clearScheduledTime ? null : scheduledTime ?? this.scheduledTime,
      userId: userId ?? this.userId,
      imageUrl: imageUrl ?? this.imageUrl, 
    );
  }
}

extension TodoPriorityExtension on TodoPriority {
  String get label {
    switch (this) {
      case TodoPriority.low:
        return 'Thấp';
      case TodoPriority.medium:
        return 'Trung bình';
      case TodoPriority.high:
        return 'Cao';
    }
  }

  int get colorValue {
    switch (this) {
      case TodoPriority.low:
        return 0xFF4CAF50;
      case TodoPriority.medium:
        return 0xFFFF9800;
      case TodoPriority.high:
        return 0xFFF44336;
    }
  }
}

extension TodoCategoryExtension on TodoCategory {
  String get label {
    switch (this) {
      case TodoCategory.work:
        return 'Công việc';
      case TodoCategory.personal:
        return 'Cá nhân';
      case TodoCategory.shopping:
        return 'Mua sắm';
      case TodoCategory.health:
        return 'Sức khỏe';
      case TodoCategory.other:
        return 'Khác';
    }
  }

  String get emoji {
    switch (this) {
      case TodoCategory.work:
        return '💼';
      case TodoCategory.personal:
        return '👤';
      case TodoCategory.shopping:
        return '🛍️';
      case TodoCategory.health:
        return '❤️';
      case TodoCategory.other:
        return '📌';
    }
  }
}
