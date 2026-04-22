// lib/screens/add_edit_todo_screen.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/todo_model.dart';
import '../services/todo_provider.dart';
import '../services/notification_service.dart';

class AddEditTodoScreen extends StatefulWidget {
  final Todo? todo;

  const AddEditTodoScreen({super.key, this.todo});

  @override
  State<AddEditTodoScreen> createState() => _AddEditTodoScreenState();
}

class _AddEditTodoScreenState extends State<AddEditTodoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();

  late TodoPriority _priority;
  late TodoCategory _category;
  DateTime? _dueDate;
  DateTime? _scheduledTime; // Ngày + giờ thực hiện
  bool _isEditing = false;

  // ── Biến xử lý ảnh ──
  File? _imageFile;
  String? _existingImageUrl;
  bool _isUploadingImage = false;

  @override
  void initState() {
    super.initState();
    _isEditing = widget.todo != null;
    if (_isEditing) {
      _titleController.text = widget.todo!.title;
      _descController.text = widget.todo!.description;
      _priority = widget.todo!.priority;
      _category = widget.todo!.category;
      _dueDate = widget.todo!.dueDate;
      _scheduledTime = widget.todo!.scheduledTime;
      _existingImageUrl = widget.todo!.imageUrl; // Load ảnh cũ nếu có
    } else {
      _priority = TodoPriority.medium;
      _category = TodoCategory.personal;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  // ── Hàm chọn ảnh từ thư viện ──
  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70, // Giảm dung lượng ảnh để upload nhanh hơn
    );
    
    if (pickedFile != null) {
      setState(() {
        _imageFile = File(pickedFile.path);
        _existingImageUrl = null; // Bỏ ảnh cũ nếu chọn ảnh mới
      });
    }
  }

  // ──Hàm upload ảnh lên Firebase Storage ──
  Future<String?> _uploadImageToFirebase(File image) async {
    try {
      String fileName = 'todo_${DateTime.now().millisecondsSinceEpoch}.jpg';
      Reference ref = FirebaseStorage.instance.ref().child('todo_images/$fileName');
      
      await ref.putFile(image);
      return await ref.getDownloadURL();
    } catch (e) {
      debugPrint("Lỗi upload ảnh: $e");
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.colorScheme.background,
      appBar: AppBar(
        title: Text(_isEditing ? 'Chỉnh sửa' : 'Thêm công việc'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Title
            _buildSectionLabel('Tiêu đề *'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _titleController,
              maxLength: 100,
              decoration: const InputDecoration(
                hintText: 'Nhập tiêu đề công việc...',
                prefixIcon: Icon(Icons.title_rounded),
              ),
              validator: (v) => v == null || v.trim().isEmpty
                  ? 'Vui lòng nhập tiêu đề'
                  : null,
            ),
            const SizedBox(height: 16),

            // Description
            _buildSectionLabel('Mô tả'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _descController,
              maxLines: 3,
              maxLength: 300,
              decoration: const InputDecoration(
                hintText: 'Thêm mô tả (không bắt buộc)...',
                prefixIcon: Icon(Icons.notes_rounded),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 16),

            // ── Khung đính kèm ảnh ──
            _buildSectionLabel('Đính kèm ảnh (Tùy chọn)'),
            const SizedBox(height: 8),
            _buildImagePicker(),
            const SizedBox(height: 16),

            // Priority
            _buildSectionLabel('Mức độ ưu tiên'),
            const SizedBox(height: 8),
            _buildPrioritySelector(),
            const SizedBox(height: 16),

            // Category
            _buildSectionLabel('Danh mục'),
            const SizedBox(height: 8),
            _buildCategorySelector(),
            const SizedBox(height: 16),

            // Due date
            _buildSectionLabel('Ngày hết hạn'),
            const SizedBox(height: 8),
            _buildDueDatePicker(context),
            const SizedBox(height: 16),

            // Scheduled Time
            _buildSectionLabel('⏰ Thời gian thực hiện'),
            const SizedBox(height: 4),
            Text(
              'Sẽ nhận thông báo khi đến giờ này',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade500,
              ),
            ),
            const SizedBox(height: 8),
            _buildScheduledTimePicker(context),
            const SizedBox(height: 32),

            // Submit button
            Consumer<TodoProvider>(
              builder: (context, provider, _) {
                bool isLoading = provider.isLoading || _isUploadingImage;
                return ElevatedButton(
                  onPressed: isLoading ? null : _submit,
                  child: isLoading
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(_isUploadingImage ? 'Đang tải ảnh lên...' : 'Đang xử lý...')
                          ],
                        )
                      : Text(_isEditing ? 'Cập nhật' : 'Thêm công việc'),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // ── Widget Hiển thị khu vực chọn ảnh ──
  Widget _buildImagePicker() {
    final bool hasImage = _imageFile != null || _existingImageUrl != null;

    return GestureDetector(
      onTap: _pickImage,
      child: Container(
        height: 150,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: hasImage ? const Color(0xFF6C63FF) : const Color(0xFFE8E7F0),
            width: hasImage ? 2 : 1,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (!hasImage)
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_photo_alternate_outlined, size: 40, color: Colors.grey.shade400),
                    const SizedBox(height: 8),
                    Text('Bấm vào đây để chọn ảnh', style: TextStyle(color: Colors.grey.shade500)),
                  ],
                ),
              if (_imageFile != null)
                Image.file(_imageFile!, width: double.infinity, fit: BoxFit.cover),
              if (_imageFile == null && _existingImageUrl != null)
                Image.network(_existingImageUrl!, width: double.infinity, fit: BoxFit.cover),
              if (hasImage)
                Positioned(
                  top: 8,
                  right: 8,
                  child: GestureDetector(
                    onTap: () => setState(() {
                      _imageFile = null;
                      _existingImageUrl = null;
                    }),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.black54,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close, color: Colors.white, size: 18),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontWeight: FontWeight.w600,
        fontSize: 14,
        color: Color(0xFF4A4870),
      ),
    );
  }

  Widget _buildPrioritySelector() {
    return Row(
      children: TodoPriority.values.map((p) {
        final isSelected = _priority == p;
        final color = Color(p.colorValue);
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _priority = p),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: isSelected ? color.withOpacity(0.15) : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? color : const Color(0xFFE8E7F0),
                  width: isSelected ? 2 : 1,
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    isSelected ? Icons.flag_rounded : Icons.flag_outlined,
                    color: isSelected ? color : Colors.grey,
                    size: 20,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    p.label,
                    style: TextStyle(
                      fontSize: 12,
                      color: isSelected ? color : Colors.grey,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCategorySelector() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: TodoCategory.values.map((c) {
        final isSelected = _category == c;
        return GestureDetector(
          onTap: () => setState(() => _category = c),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected
                  ? const Color(0xFF6C63FF).withOpacity(0.1)
                  : Colors.white,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: isSelected
                    ? const Color(0xFF6C63FF)
                    : const Color(0xFFE8E7F0),
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(c.emoji, style: const TextStyle(fontSize: 16)),
                const SizedBox(width: 6),
                Text(
                  c.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                    color: isSelected
                        ? const Color(0xFF6C63FF)
                        : const Color(0xFF6B6892),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDueDatePicker(BuildContext context) {
    return GestureDetector(
      onTap: () => _pickDate(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _dueDate != null
                ? const Color(0xFF6C63FF)
                : const Color(0xFFE8E7F0),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today_rounded,
              color:
                  _dueDate != null ? const Color(0xFF6C63FF) : Colors.grey,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _dueDate != null
                    ? DateFormat('dd/MM/yyyy').format(_dueDate!)
                    : 'Chọn ngày hết hạn',
                style: TextStyle(
                  color: _dueDate != null
                      ? const Color(0xFF2D2B55)
                      : const Color(0xFF9E9BC0),
                  fontSize: 15,
                ),
              ),
            ),
            if (_dueDate != null)
              GestureDetector(
                onTap: () => setState(() => _dueDate = null),
                child: const Icon(Icons.close_rounded,
                    size: 18, color: Colors.grey),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildScheduledTimePicker(BuildContext context) {
    final bool hasSchedule = _scheduledTime != null;
    final bool isPast =
        hasSchedule && _scheduledTime!.isBefore(DateTime.now());

    return GestureDetector(
      onTap: () => _pickScheduledTime(context),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: hasSchedule
              ? (isPast
                  ? Colors.orange.shade50
                  : const Color(0xFF6C63FF).withOpacity(0.06))
              : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: hasSchedule
                ? (isPast ? Colors.orange : const Color(0xFF6C63FF))
                : const Color(0xFFE8E7F0),
            width: hasSchedule ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: hasSchedule
                    ? (isPast
                        ? Colors.orange.withOpacity(0.15)
                        : const Color(0xFF6C63FF).withOpacity(0.12))
                    : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                hasSchedule
                    ? Icons.notifications_active_rounded
                    : Icons.notifications_outlined,
                color: hasSchedule
                    ? (isPast ? Colors.orange : const Color(0xFF6C63FF))
                    : Colors.grey,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasSchedule
                        ? DateFormat('EEEE, dd/MM/yyyy', 'vi')
                            .format(_scheduledTime!)
                        : 'Chọn ngày & giờ thực hiện',
                    style: TextStyle(
                      color: hasSchedule
                          ? (isPast ? Colors.orange : const Color(0xFF2D2B55))
                          : const Color(0xFF9E9BC0),
                      fontSize: 14,
                      fontWeight: hasSchedule
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  ),
                  if (hasSchedule) ...[
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(Icons.access_time_rounded,
                            size: 13,
                            color: isPast ? Colors.orange : const Color(0xFF6C63FF)),
                        const SizedBox(width: 4),
                        Text(
                          DateFormat('HH:mm').format(_scheduledTime!),
                          style: TextStyle(
                            fontSize: 13,
                            color: isPast
                                ? Colors.orange
                                : const Color(0xFF6C63FF),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (isPast) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: Colors.orange.shade100,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'Đã qua',
                              style: TextStyle(
                                  fontSize: 10, color: Colors.orange),
                            ),
                          ),
                        ] else ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color:
                                  const Color(0xFF6C63FF).withOpacity(0.12),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              '🔔 Sẽ nhận thông báo',
                              style: TextStyle(
                                  fontSize: 10,
                                  color: Color(0xFF6C63FF)),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (hasSchedule)
              GestureDetector(
                onTap: () => setState(() => _scheduledTime = null),
                child: Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Icon(Icons.close_rounded,
                      size: 18, color: Colors.grey.shade400),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF6C63FF),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _dueDate = picked);
    }
  }

  Future<void> _pickScheduledTime(BuildContext context) async {
    final now = DateTime.now();
    final initialDate = _scheduledTime ?? now;

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate.isBefore(now) ? now : initialDate,
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 365 * 3)),
      helpText: 'Chọn ngày thực hiện',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF6C63FF),
            ),
          ),
          child: child!,
        );
      },
    );

    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initialDate),
      helpText: 'Chọn giờ thực hiện',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF6C63FF),
            ),
          ),
          child: child!,
        );
      },
    );

    if (pickedTime == null || !mounted) return;

    final combined = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    setState(() => _scheduledTime = combined);
  }

  // ── Cập nhật hàm submit để xử lý ảnh ──
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    // Bắt đầu trạng thái loading cho ảnh
    setState(() {
      _isUploadingImage = true;
    });

    String? finalImageUrl = _existingImageUrl; 

    // Nếu người dùng có chọn ảnh mới thì upload
    if (_imageFile != null) {
      final uploadedUrl = await _uploadImageToFirebase(_imageFile!);
      if (uploadedUrl != null) {
        finalImageUrl = uploadedUrl;
      }
    }

    setState(() {
      _isUploadingImage = false;
    });

    if (!mounted) return;

    final provider = context.read<TodoProvider>();

    if (_isEditing) {
      final updated = widget.todo!.copyWith(
        title: _titleController.text.trim(),
        description: _descController.text.trim(),
        priority: _priority,
        category: _category,
        dueDate: _dueDate,
        scheduledTime: _scheduledTime,
        clearScheduledTime: _scheduledTime == null,
        imageUrl: finalImageUrl, // Truyền link ảnh vào
      );
      await provider.updateTodo(updated);

      if (_scheduledTime != null) {
        await NotificationService().scheduleNotification(
          todoId: updated.id,
          title: updated.title,
          description: updated.description,
          scheduledTime: _scheduledTime!,
        );
      } else {
        await NotificationService().cancelNotification(updated.id);
      }
    } else {
      final id = const Uuid().v4();
      final newTodo = Todo(
        id: id,
        title: _titleController.text.trim(),
        description: _descController.text.trim(),
        priority: _priority,
        category: _category,
        dueDate: _dueDate,
        scheduledTime: _scheduledTime,
        createdAt: DateTime.now(),
        imageUrl: finalImageUrl, 
      );
      await provider.addTodo(newTodo);

      if (_scheduledTime != null) {
        await NotificationService().scheduleNotification(
          todoId: id,
          title: newTodo.title,
          description: newTodo.description,
          scheduledTime: _scheduledTime!,
        );
      }
    }

    if (mounted) Navigator.pop(context);
  }
}
