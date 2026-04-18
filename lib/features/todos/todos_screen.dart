// lib/features/todos/todos_screen.dart

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/route_constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/todo_provider.dart';
import '../../shared/widgets/app_snackbar.dart';
import '../../shared/widgets/error_widget.dart';
import '../../shared/widgets/loading_widget.dart';
import '../../shared/widgets/top_app_bar_widget.dart';

class TodosScreen extends StatefulWidget {
  const TodosScreen({super.key});

  @override
  State<TodosScreen> createState() => _TodosScreenState();
}

class _TodosScreenState extends State<TodosScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _loadData() {
    final token = context.read<AuthProvider>().authToken;
    if (token != null) context.read<TodoProvider>().loadTodos(authToken: token);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final token = context.read<AuthProvider>().authToken;
      if (token != null) {
        context.read<TodoProvider>().loadMoreTodos(authToken: token);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider    = context.watch<TodoProvider>();
    final token       = context.read<AuthProvider>().authToken ?? '';
    final isDark      = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: TopAppBarWidget(
        title: 'Todo Saya',
        withSearch: true,
        searchHint: 'Cari todo...',
        onSearchChanged: (query) {
          context.read<TodoProvider>().updateSearchQuery(query);
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(RouteConstants.todosAdd).then((_) => _loadData()),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // ── Filter Chips ──
          _FilterBar(provider: provider, isDark: isDark, colorScheme: colorScheme),

          // ── List ──
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async => _loadData(),
              child: switch (provider.status) {
                TodoStatus.loading || TodoStatus.initial =>
                const LoadingWidget(message: 'Memuat todo...'),
                TodoStatus.error =>
                    AppErrorWidget(message: provider.errorMessage, onRetry: _loadData),
                _ => provider.todos.isEmpty
                    ? _EmptyState(isDark: isDark)
                    : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                  itemCount: provider.todos.length + (provider.hasMore ? 1 : 0),
                  itemBuilder: (_, i) {
                    if (i == provider.todos.length) {
                      return const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    final todo = provider.todos[i];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _TodoCard(
                        todo: todo,
                        isDark: isDark,
                        colorScheme: colorScheme,
                        onTap: () => context
                            .push(RouteConstants.todosDetail(todo.id))
                            .then((_) => _loadData()),
                        onToggle: () async {
                          final success = await provider.editTodo(
                            authToken:   token,
                            todoId:      todo.id,
                            title:       todo.title,
                            description: todo.description,
                            isDone:      !todo.isDone,
                          );
                          if (!success && mounted) {
                            showAppSnackBar(context,
                                message: provider.errorMessage,
                                type: SnackBarType.error);
                          }
                        },
                      ),
                    );
                  },
                ),
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.provider,
    required this.isDark,
    required this.colorScheme,
  });

  final TodoProvider provider;
  final bool isDark;
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      color: isDark ? const Color(0xFF13131F) : const Color(0xFFF5F4FF),
      child: Row(
        children: [
          Expanded(
            child: SegmentedButton<TodoFilter>(
              segments: const [
                ButtonSegment(
                  value: TodoFilter.all,
                  label: Text('Semua'),
                  icon: Icon(Icons.list_rounded, size: 18),
                ),
                ButtonSegment(
                  value: TodoFilter.done,
                  label: Text('Selesai'),
                  icon: Icon(Icons.check_circle_rounded, size: 18),
                ),
                ButtonSegment(
                  value: TodoFilter.pending,
                  label: Text('Belum'),
                  icon: Icon(Icons.pending_rounded, size: 18),
                ),
              ],
              selected: {provider.filter},
              onSelectionChanged: (s) => provider.setFilter(s.first),
              style: ButtonStyle(
                textStyle: WidgetStateProperty.all(
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.isDark});
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF252538)
                  : const Color(0xFFEEECFF),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.inbox_outlined,
              size: 56,
              color: isDark
                  ? const Color(0xFF7C73FF)
                  : const Color(0xFF6C63FF),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Belum ada todo',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : const Color(0xFF1A1A2E),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Ketuk tombol + untuk menambahkan',
            style: TextStyle(
              color: isDark ? const Color(0xFF888AAA) : const Color(0xFF999AAB),
            ),
          ),
        ],
      ),
    );
  }
}

class _TodoCard extends StatelessWidget {
  const _TodoCard({
    required this.todo,
    required this.isDark,
    required this.colorScheme,
    required this.onTap,
    required this.onToggle,
  });

  final todo;
  final bool isDark;
  final ColorScheme colorScheme;
  final VoidCallback onTap;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E2E) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: todo.isDone
              ? Border.all(color: const Color(0xFF43D9AD).withOpacity(0.4), width: 1.5)
              : null,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.2 : 0.06),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // Checkbox
              GestureDetector(
                onTap: onToggle,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: todo.isDone
                        ? const Color(0xFF43D9AD)
                        : Colors.transparent,
                    border: Border.all(
                      color: todo.isDone
                          ? const Color(0xFF43D9AD)
                          : isDark
                          ? const Color(0xFF444460)
                          : const Color(0xFFCCCCDD),
                      width: 2,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: todo.isDone
                      ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
                      : null,
                ),
              ),
              const SizedBox(width: 14),

              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      todo.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: todo.isDone
                            ? (isDark ? const Color(0xFF888AAA) : const Color(0xFF999AAB))
                            : (isDark ? Colors.white : const Color(0xFF1A1A2E)),
                        decoration: todo.isDone ? TextDecoration.lineThrough : null,
                        decorationColor: isDark
                            ? const Color(0xFF888AAA)
                            : const Color(0xFF999AAB),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      todo.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? const Color(0xFF666688) : const Color(0xFFAAAAAA),
                      ),
                    ),
                  ],
                ),
              ),

              // Status badge
              if (todo.isDone)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF43D9AD).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Selesai',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF43D9AD),
                    ),
                  ),
                )
              else
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: isDark ? const Color(0xFF444460) : const Color(0xFFCCCCDD),
                ),
            ],
          ),
        ),
      ),
    );
  }
}