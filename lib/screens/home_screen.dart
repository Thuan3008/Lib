// lib/screens/home_screen.dart

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:todoapp/services/todo_provider.dart';
import '../models/todo_model.dart';
import '../services/todo_provider.dart';
import '../widgets/todo_card.dart';
import '../widgets/stats_card.dart';
import '../widgets/filter_chips.dart';
import 'add_edit_todo_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  late AnimationController _fabAnimController;
  late Animation<double> _fabScaleAnim;

  @override
  void initState() {
    super.initState();
    _fabAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _fabScaleAnim = Tween<double>(begin: 1.0, end: 0.9).animate(
      CurvedAnimation(parent: _fabAnimController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _fabAnimController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: Consumer<TodoProvider>(
        builder: (context, provider, child) {
          return StreamBuilder<List<Todo>>(
            stream: provider.getTodosStream(),
            builder: (context, snapshot) {
              if (snapshot.hasData) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  provider.setTodos(snapshot.data!);
                });
              }

              return CustomScrollView(
                slivers: [
                  // App Bar
                  _buildSliverAppBar(context, provider),

                  // Stats Card
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                      child: StatsCard(
                        total: provider.totalCount,
                        completed: provider.completedCount,
                        pending: provider.pendingCount,
                      ),
                    ),
                  ),

                  // Search bar
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: _buildSearchBar(context, provider),
                    ),
                  ),

                  // Filter chips
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                      child: FilterChipsWidget(provider: provider),
                    ),
                  ),

                  // Error message
                  if (provider.error != null)
                    SliverToBoxAdapter(child: _buildErrorBanner(provider)),

                  // Loading or Todo list
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      provider.todos.isEmpty)
                    const SliverFillRemaining(
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (provider.todos.isEmpty)
                    SliverFillRemaining(child: _buildEmptyState(context))
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate((context, index) {
                          final todo = provider.todos[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: TodoCard(
                              todo: todo,
                              onToggle: () => provider.toggleTodo(
                                todo.id,
                                todo.isCompleted,
                              ),
                              onDelete: () =>
                                  _confirmDelete(context, provider, todo.id),
                              onEdit: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => AddEditTodoScreen(todo: todo),
                                ),
                              ),
                            ),
                          );
                        }, childCount: provider.todos.length),
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
      floatingActionButton: _buildFAB(context),
    );
  }

 Widget _buildSliverAppBar(BuildContext context, TodoProvider provider) {
    final theme = Theme.of(context);
    return SliverAppBar(
      expandedHeight: 120,
      floating: false,
      pinned: true,
      backgroundColor: theme.colorScheme.background,
      flexibleSpace: FlexibleSpaceBar(
        title: Text('My Tasks ✨', style: theme.textTheme.headlineMedium),
        titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
        collapseMode: CollapseMode.pin,
      ),
      actions: [
        // logout
        IconButton(
          icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
          tooltip: 'Đăng xuất',
          onPressed: () async {
            // Hiện hộp thoại xác nhận
            bool? confirm = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Đăng xuất'),
                content: const Text('Bạn có chắc chắn muốn đăng xuất khỏi tài khoản này?'),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false), // Nút Hủy
                    child: const Text('Hủy', style: TextStyle(color: Colors.grey)),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context, true), // Nút Đồng ý
                    child: const Text(
                      'Đăng xuất', 
                      style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)
                    ),
                  ),
                ],
              ),
            );

            // Nếu người dùng chọn Đồng ý -> Gọi lệnh Đăng xuất
            if (confirm == true) {
              context.read<TodoProvider>().clearData();
              await FirebaseAuth.instance.signOut();
            }
          },
        ),

        // Xóa đã hoàn thành
        if (provider.completedCount > 0)
          IconButton(
            icon: const Icon(Icons.cleaning_services_rounded),
            tooltip: 'Xóa đã hoàn thành',
            onPressed: () => _confirmDeleteCompleted(context, provider),
          ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildSearchBar(BuildContext context, TodoProvider provider) {
    return TextField(
      controller: _searchController,
      onChanged: provider.setSearchQuery,
      decoration: InputDecoration(
        hintText: 'Tìm kiếm công việc...',
        prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF6C63FF)),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear_rounded),
                onPressed: () {
                  _searchController.clear();
                  provider.setSearchQuery('');
                },
              )
            : null,
      ),
    );
  }

  Widget _buildErrorBanner(TodoProvider provider) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.red),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              provider.error!,
              style: const TextStyle(color: Colors.red, fontSize: 13),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 18),
            onPressed: provider.clearError,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: const Color(0xFF6C63FF).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.task_alt_rounded,
              size: 60,
              color: Color(0xFF6C63FF),
            ),
          ),
          const SizedBox(height: 24),
          Text('Không có công việc nào!', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            'Nhấn + để thêm công việc mới',
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildFAB(BuildContext context) {
    return ScaleTransition(
      scale: _fabScaleAnim,
      child: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddEditTodoScreen()),
          );
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Thêm mới',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  void _confirmDelete(
    BuildContext context,
    TodoProvider provider,
    String id,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Xóa công việc?'),
        content: const Text('Bạn có chắc muốn xóa công việc này không?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      provider.deleteTodo(id);
    }
  }

  void _confirmDeleteCompleted(
    BuildContext context,
    TodoProvider provider,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Xóa tất cả đã hoàn thành?'),
        content: Text(
          'Sẽ xóa ${provider.completedCount} công việc đã hoàn thành. Không thể hoàn tác!',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Xóa tất cả'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      provider.deleteCompletedTodos();
    }
  }
}
