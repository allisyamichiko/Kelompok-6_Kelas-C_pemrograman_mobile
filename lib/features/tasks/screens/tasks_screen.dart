import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/state/teamly_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/teamly_models.dart';
import '../../dashboard/screens/main_shell.dart';

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> with SingleTickerProviderStateMixin {
  String _activeView = 'board'; // 'board' | 'list' | 'docs'
  String _search = '';
  String _priorityFilter = 'all';
  int _selectedColumnIndex = 0;
  late final PageController _columnPageController;

  static const _columns = [
    ('todo', 'To Do', AppTheme.muted, Icons.circle_outlined),
    ('doing', 'In Progress', AppTheme.primary, Icons.timelapse_rounded),
    ('review', 'In Review', AppTheme.indigo, Icons.rate_review_outlined),
    ('done', 'Done', AppTheme.success, Icons.check_circle_outline_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _columnPageController = PageController();
  }

  @override
  void dispose() {
    _columnPageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(teamlyProvider);
    final project = state.currentProject;
    final projectName = project?.name ?? 'Project Saya';
    final allTasks = state.currentTasks;

    final filtered = allTasks.where((t) {
      final q = _search.trim().toLowerCase();
      final matchQ = q.isEmpty ||
          t.title.toLowerCase().contains(q) ||
          t.description.toLowerCase().contains(q) ||
          t.assigneeName.toLowerCase().contains(q) ||
          t.issueKey.toLowerCase().contains(q);
      final matchPrio = _priorityFilter == 'all' || t.priority == _priorityFilter;
      return matchQ && matchPrio;
    }).toList();

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      appBar: AppBar(
        backgroundColor: AppTheme.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              projectName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppTheme.ink,
              ),
            ),
            const Text(
              'Manajemen Tugas & Progres Tim',
              style: TextStyle(fontSize: 11, color: AppTheme.muted, fontWeight: FontWeight.w500),
            ),
          ],
        ),
        actions: [
          if (state.isProjectLeader)
            IconButton(
              tooltip: 'Tambah Tugas',
              onPressed: () => _showCreateIssueModal(
                context,
                ref,
                initialStatus: _columns[_selectedColumnIndex].$1,
              ),
              icon: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.add_rounded, color: Colors.white, size: 18),
              ),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: project == null
          ? _buildEmptyProjectState(context, ref)
          : Column(
              children: [
                _buildViewSwitcher(),
                if (_activeView != 'docs') _buildSearchAndFilterBar(),
                Expanded(
                  child: _activeView == 'docs'
                      ? _buildDocsView(context, ref, project)
                      : (_activeView == 'list'
                          ? _buildListView(context, ref, filtered)
                          : _buildBoardView(context, ref, filtered)),
                ),
              ],
            ),
    );
  }

  Widget _buildViewSwitcher() {
    return Container(
      color: AppTheme.surface,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: AppTheme.canvas,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.borderSubtle),
        ),
        child: Row(
          children: [
            _buildSwitchItem('board', Icons.view_kanban_outlined, 'Papan'),
            _buildSwitchItem('list', Icons.format_list_bulleted_rounded, 'Daftar'),
            _buildSwitchItem('docs', Icons.description_outlined, 'Dokumen'),
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchItem(String key, IconData icon, String label) {
    final active = _activeView == key;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _activeView = key),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: active ? AppTheme.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: active ? AppTheme.primary : AppTheme.muted,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? AppTheme.primaryDark : AppTheme.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchAndFilterBar() {
    return Container(
      color: AppTheme.surface,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 38,
              decoration: BoxDecoration(
                color: AppTheme.canvas,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.borderStrong),
              ),
              child: TextField(
                style: const TextStyle(fontSize: 13, color: AppTheme.ink),
                decoration: const InputDecoration(
                  hintText: 'Cari tugas atau kode (KAN-1)...',
                  hintStyle: TextStyle(color: AppTheme.subtle, fontSize: 13),
                  prefixIcon: Icon(Icons.search_rounded, size: 18, color: AppTheme.muted),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 8),
                ),
                onChanged: (v) => setState(() => _search = v),
              ),
            ),
          ),
          const SizedBox(width: 8),
          PopupMenuButton<String>(
            tooltip: 'Filter Prioritas',
            initialValue: _priorityFilter,
            onSelected: (val) => setState(() => _priorityFilter = val),
            color: AppTheme.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'all', child: Text('Semua Prioritas')),
              PopupMenuItem(value: 'high', child: Text('Prioritas Tinggi')),
              PopupMenuItem(value: 'medium', child: Text('Prioritas Sedang')),
              PopupMenuItem(value: 'low', child: Text('Prioritas Rendah')),
            ],
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: _priorityFilter != 'all' ? AppTheme.primaryLight : AppTheme.canvas,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _priorityFilter != 'all' ? AppTheme.primaryBorder : AppTheme.borderStrong,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.filter_list_rounded,
                    size: 16,
                    color: _priorityFilter != 'all' ? AppTheme.primary : AppTheme.muted,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _priorityFilter == 'all'
                        ? 'Filter'
                        : (_priorityFilter == 'high'
                            ? 'Tinggi'
                            : (_priorityFilter == 'medium' ? 'Sedang' : 'Rendah')),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _priorityFilter != 'all' ? AppTheme.primaryDark : AppTheme.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBoardView(BuildContext context, WidgetRef ref, List<TaskModel> tasks) {
    return Column(
      children: [
        // Horizontal Column Indicators (Swipe or Tap)
        Container(
          color: AppTheme.surface,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(_columns.length, (idx) {
                final col = _columns[idx];
                final count = tasks.where((t) => t.status == col.$1).length;
                final isSelected = _selectedColumnIndex == idx;

                return GestureDetector(
                  onTap: () {
                    setState(() => _selectedColumnIndex = idx);
                    _columnPageController.animateToPage(
                      idx,
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                    );
                  },
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: isSelected ? col.$3.withValues(alpha: 0.12) : AppTheme.canvas,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected ? col.$3 : AppTheme.borderSubtle,
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(col.$4, size: 14, color: isSelected ? col.$3 : AppTheme.muted),
                        const SizedBox(width: 6),
                        Text(
                          col.$2,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                            color: isSelected ? col.$3 : AppTheme.muted,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: isSelected ? col.$3 : AppTheme.borderStrong,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$count',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: isSelected ? Colors.white : AppTheme.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
        const Divider(height: 1, color: AppTheme.borderSubtle),
        // Swipeable column view
        Expanded(
          child: PageView.builder(
            controller: _columnPageController,
            itemCount: _columns.length,
            onPageChanged: (idx) => setState(() => _selectedColumnIndex = idx),
            itemBuilder: (context, idx) {
              final col = _columns[idx];
              final colTasks = tasks.where((t) => t.status == col.$1).toList();
              return _buildMobileColumnList(context, ref, col.$1, col.$2, col.$3, colTasks);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMobileColumnList(
    BuildContext context,
    WidgetRef ref,
    String statusId,
    String title,
    Color statusColor,
    List<TaskModel> tasks,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (tasks.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.borderSubtle),
            ),
            child: Column(
              children: [
                const Icon(Icons.inbox_outlined, size: 42, color: AppTheme.subtle),
                const SizedBox(height: 8),
                Text(
                  'Belum ada tugas di status "$title"',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.muted),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Geser kolom lain atau ketuk tombol tambah di bawah.',
                  style: TextStyle(fontSize: 11.5, color: AppTheme.subtle),
                ),
              ],
            ),
          )
        else
          ...tasks.map((task) => _buildMobileTaskCard(context, ref, task)),
        const SizedBox(height: 12),
        if (ref.watch(teamlyProvider).isProjectLeader)
          OutlinedButton.icon(
            onPressed: () =>
                _showCreateIssueModal(context, ref, initialStatus: statusId),
            style: OutlinedButton.styleFrom(
              backgroundColor: AppTheme.surface,
              foregroundColor: AppTheme.primaryDark,
              side: const BorderSide(color: AppTheme.primaryBorder),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            icon: const Icon(Icons.add_rounded,
                size: 18, color: AppTheme.primary),
            label: Text('Tambah Tugas di $title',
                style: const TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 13)),
          ),
        const SizedBox(height: 32),
      ],
    );
  }

  Widget _buildMobileTaskCard(BuildContext context, WidgetRef ref, TaskModel task) {
    Color priorityColor = AppTheme.muted;
    String priorityText = 'Sedang';

    if (task.priority == 'high') {
      priorityColor = AppTheme.danger;
      priorityText = 'Tinggi';
    } else if (task.priority == 'low') {
      priorityColor = AppTheme.success;
      priorityText = 'Rendah';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderSubtle),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _showTaskDetailSheet(context, ref, task),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryLight,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppTheme.primaryBorder),
                      ),
                      child: Text(
                        task.issueKey,
                        style: const TextStyle(
                          color: AppTheme.primaryDark,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: priorityColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            task.priority == 'high'
                                ? Icons.arrow_upward_rounded
                                : (task.priority == 'low' ? Icons.arrow_downward_rounded : Icons.drag_handle_rounded),
                            size: 11,
                            color: priorityColor,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            priorityText,
                            style: TextStyle(
                              color: priorityColor,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    if (task.subtasks.isNotEmpty)
                      Row(
                        children: [
                          const Icon(Icons.check_circle_outline_rounded, size: 13, color: AppTheme.muted),
                          const SizedBox(width: 3),
                          Text(
                            '${task.subtasks.where((s) => s.isDone).length}/${task.subtasks.length}',
                            style: const TextStyle(fontSize: 11, color: AppTheme.muted, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  task.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.ink,
                    height: 1.3,
                  ),
                ),
                if (task.description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    task.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: AppTheme.muted),
                  ),
                ],
                const SizedBox(height: 10),
                const Divider(height: 1, color: AppTheme.borderSubtle),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (task.deadline != null && task.deadline!.isNotEmpty) ...[
                      const Icon(Icons.calendar_today_rounded, size: 12, color: AppTheme.muted),
                      const SizedBox(width: 4),
                      Text(
                        task.deadline!,
                        style: const TextStyle(fontSize: 11, color: AppTheme.muted, fontWeight: FontWeight.w500),
                      ),
                    ],
                    const Spacer(),
                    CircleAvatar(
                      radius: 11,
                      backgroundColor: AppTheme.primaryLight,
                      child: Text(
                        task.assigneeName.isNotEmpty ? task.assigneeName[0].toUpperCase() : 'U',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primaryDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      task.assigneeName,
                      style: const TextStyle(fontSize: 11, color: AppTheme.ink, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildListView(BuildContext context, WidgetRef ref, List<TaskModel> tasks) {
    if (tasks.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.assignment_outlined, size: 48, color: AppTheme.subtle),
              SizedBox(height: 10),
              Text(
                'Belum ada tugas yang cocok',
                style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.muted),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: tasks.length,
      itemBuilder: (ctx, i) => _buildMobileTaskCard(context, ref, tasks[i]),
    );
  }

  Widget _buildDocsView(BuildContext context, WidgetRef ref, ProjectModel project) {
    final docs = ref.watch(teamlyProvider).currentDocs;
    final isLeader = ref.watch(teamlyProvider).isProjectLeader;

    final templates = [
      (
        'Product Requirements Document (PRD)',
        'Kebutuhan fitur produk, user stories, dan alur aplikasi.',
        'https://docs.google.com/document/d/1BxiMVs0XRA5nFMdKvBdBZjgmUUqptlbs74OgvE2upms/edit?usp=sharing'
      ),
      (
        'Software Architecture & Tech Stack',
        'Diagram arsitektur sistem, skema basis data, dan dokumentasi API.',
        'https://docs.google.com/document/create'
      ),
      (
        'Sprint Meeting Notes & Action Items',
        'Catatan koordinasi tim, pembagian tugas harian, dan evaluasi kendala.',
        'https://docs.google.com/document/create'
      ),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Clean Orange Hero Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: AppTheme.primaryGradient,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primary.withValues(alpha: 0.25),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.description_rounded, color: Colors.white, size: 24),
                  const SizedBox(width: 8),
                  const Text(
                    'Integrasi Google Docs',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: const Text(
                      'Live Sync',
                      style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Tautkan Google Docs tim agar spesifikasi fitur dan catatan sprint tersimpan rapi dan mudah diakses semua anggota.',
                style: TextStyle(color: Colors.white70, fontSize: 12.5, height: 1.4),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppTheme.primaryDark,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () => _showAddDocDialog(context, ref, project.id),
                icon: const Icon(Icons.link_rounded, size: 16),
                label: const Text('+ Tautkan Google Doc Baru', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'DOKUMEN TERHUBUNG',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.muted, letterSpacing: 0.5),
        ),
        const SizedBox(height: 10),
        if (docs.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.borderSubtle),
            ),
            child: const Center(
              child: Text(
                'Belum ada Google Docs tertaut. Gunakan tombol di atas atau template cepat di bawah.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: AppTheme.muted),
              ),
            ),
          )
        else
          ...docs.map((doc) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.borderSubtle),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: const Color(0xFF4285F4).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.description_rounded, color: Color(0xFF4285F4), size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            doc.title,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppTheme.ink),
                          ),
                          Text(
                            'Oleh ${doc.author} · ${doc.updatedAt}',
                            style: const TextStyle(fontSize: 11, color: AppTheme.muted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Buka di Google Docs',
                      onPressed: () => _openGoogleDocs(context, doc.url),
                      icon: const Icon(Icons.open_in_new_rounded, color: AppTheme.primary, size: 20),
                    ),
                    if (isLeader)
                      IconButton(
                        tooltip: 'Hapus Tautan',
                        onPressed: () => ref.read(teamlyProvider.notifier).deleteProjectDoc(doc.id),
                        icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.subtle, size: 20),
                      ),
                  ],
                ),
              )),
        const SizedBox(height: 20),
        const Text(
          'TEMPLATE GOOGLE DOCS CEPAT',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.muted, letterSpacing: 0.5),
        ),
        const SizedBox(height: 10),
        ...templates.map((tpl) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.borderSubtle),
              ),
              child: Row(
                children: [
                  const Icon(Icons.auto_stories_rounded, color: AppTheme.primary, size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tpl.$1, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppTheme.ink)),
                        const SizedBox(height: 2),
                        Text(tpl.$2, style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      ref.read(teamlyProvider.notifier).addProjectDoc(
                            projectId: project.id,
                            title: tpl.$1,
                            url: tpl.$3,
                          );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('${tpl.$1} ditambahkan ke Dokumen Project!')),
                      );
                    },
                    child: const Text('Gunakan', style: TextStyle(color: AppTheme.primaryDark, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            )),
      ],
    );
  }

  Future<void> _openGoogleDocs(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.scheme != 'https' ||
        (uri.host != 'docs.google.com' && uri.host != 'drive.google.com')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tautan Google Docs tidak valid.')),
      );
      return;
    }

    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Google Docs tidak dapat dibuka di perangkat ini.'),
          ),
        );
      }
    } on PlatformException {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal membuka Google Docs. Periksa browser atau aplikasi Docs.'),
        ),
      );
    }
  }

  void _showAddDocDialog(BuildContext context, WidgetRef ref, int projectId) {
    final titleCtrl = TextEditingController();
    final urlCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Tautkan Dokumen Google Docs', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Judul Dokumen',
                hintText: 'e.g., Product Requirements Document',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: urlCtrl,
              decoration: const InputDecoration(
                labelText: 'Tautan URL Google Docs',
                hintText: 'https://docs.google.com/document/d/...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.primary),
            onPressed: () async {
              final title = titleCtrl.text.trim();
              final url = urlCtrl.text.trim();
              final uri = Uri.tryParse(url);
              if (title.isEmpty ||
                  uri == null ||
                  uri.scheme != 'https' ||
                  (uri.host != 'docs.google.com' &&
                      uri.host != 'drive.google.com')) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(
                    content: Text('Isi judul dan tautan Google Docs yang valid.'),
                  ),
                );
                return;
              }
              await ref.read(teamlyProvider.notifier).addProjectDoc(
                    projectId: projectId,
                    title: title,
                    url: url,
                  );
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Dokumen Google Docs berhasil ditautkan!')),
              );
            },
            child: const Text('Tautkan'),
          ),
        ],
      ),
    ).whenComplete(() {
      titleCtrl.dispose();
      urlCtrl.dispose();
    });
  }

  void _showCreateIssueModal(BuildContext context, WidgetRef ref, {String initialStatus = 'todo'}) {
    if (!ensureAuthenticated(context, ref, 'membuat tugas baru')) return;
    if (!ref.read(teamlyProvider).isProjectLeader) return;
    var title = '';
    var description = '';
    String selectedPriority = 'medium';
    String selectedStatus = initialStatus;
    int? selectedAssigneeId;
    String? selectedDueDate;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final members = ref.read(teamlyProvider).currentMembers;
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(color: AppTheme.primaryLight, borderRadius: BorderRadius.circular(8)),
                        child: const Icon(Icons.assignment_add, color: AppTheme.primaryDark, size: 16),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Buat Tugas Baru',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.ink),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, color: AppTheme.muted),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    autofocus: true,
                    onChanged: (value) => title = value,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.ink),
                    decoration: const InputDecoration(
                      labelText: 'Ringkasan Tugas (Summary)*',
                      hintText: 'e.g. Rancang UI dashboard dan integrasi API',
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    minLines: 2,
                    maxLines: 4,
                    onChanged: (value) => description = value,
                    decoration: const InputDecoration(
                      labelText: 'Deskripsi dan hasil yang diharapkan',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Pengaturan tugas',
                    style: TextStyle(
                      color: AppTheme.muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: selectedStatus,
                          isExpanded: true,
                          decoration: _taskDropdownDecoration('Status'),
                          items: _columns
                              .map((column) => DropdownMenuItem(
                                    value: column.$1,
                                    child: Text(column.$2,
                                        overflow: TextOverflow.ellipsis),
                                  ))
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setModalState(() => selectedStatus = value);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: selectedPriority,
                          isExpanded: true,
                          decoration: _taskDropdownDecoration('Prioritas'),
                          items: const [
                            DropdownMenuItem(
                                value: 'low', child: Text('Rendah')),
                            DropdownMenuItem(
                                value: 'medium', child: Text('Sedang')),
                            DropdownMenuItem(
                                value: 'high', child: Text('Tinggi')),
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              setModalState(() => selectedPriority = value);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: selectedAssigneeId ?? -1,
                    isExpanded: true,
                    decoration:
                        _taskDropdownDecoration('Penanggung jawab'),
                    items: [
                      const DropdownMenuItem(
                          value: -1, child: Text('Belum ditentukan')),
                      ...members.map(
                        (member) => DropdownMenuItem(
                          value: member.id,
                          child: Text('${member.name} · ${member.role}',
                              overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ],
                    onChanged: (value) => setModalState(
                      () => selectedAssigneeId =
                          value == null || value == -1 ? null : value,
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate:
                            DateTime.now().add(const Duration(days: 7)),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (picked != null) {
                        setModalState(() => selectedDueDate =
                            picked.toIso8601String().split('T').first);
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      foregroundColor: AppTheme.ink,
                      side: const BorderSide(color: AppTheme.borderStrong),
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.calendar_today_rounded,
                        size: 16, color: AppTheme.primary),
                    label: Text(selectedDueDate ?? 'Tenggat waktu (opsional)'),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () async {
                      final trimmedTitle = title.trim();
                      if (trimmedTitle.isEmpty) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(
                              content: Text('Ringkasan tugas wajib diisi.')),
                        );
                        return;
                      }
                      await ref.read(teamlyProvider.notifier).createTask(
                            title: trimmedTitle,
                            description: description.trim(),
                            status: selectedStatus,
                            priority: selectedPriority,
                            deadline: selectedDueDate,
                            assigneeId: selectedAssigneeId,
                          );
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Tugas "$trimmedTitle" berhasil ditambahkan!')),
                        );
                      }
                    },
                    child: const Text('Simpan Tugas', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  InputDecoration _taskDropdownDecoration(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: AppTheme.surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.borderStrong),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.borderStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: AppTheme.primary, width: 1.5),
        ),
      );

  void _showTaskDetailSheet(BuildContext context, WidgetRef ref, TaskModel task) {
    final titleCtrl = TextEditingController(text: task.title);
    final descCtrl = TextEditingController(text: task.description);
    final commentCtrl = TextEditingController();
    final subtaskCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDetailState) {
          final liveTask = ref.watch(teamlyProvider).allTasks.firstWhere((t) => t.id == task.id, orElse: () => task);
          final isLeader = ref.watch(teamlyProvider).isProjectLeader;

          return DraggableScrollableSheet(
            initialChildSize: 0.88,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            expand: false,
            builder: (ctx, scrollController) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ListView(
                controller: scrollController,
                children: [
                  const SizedBox(height: 8),
                  // Drag Handle
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(color: AppTheme.borderStrong, borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Header
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryLight,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppTheme.primaryBorder),
                        ),
                        child: Text(
                          liveTask.issueKey,
                          style: const TextStyle(color: AppTheme.primaryDark, fontWeight: FontWeight.w800, fontSize: 11),
                        ),
                      ),
                      const Spacer(),
                      // Status Dropdown
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryLight,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppTheme.primaryBorder),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: liveTask.status,
                            icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.primaryDark, size: 16),
                            style: const TextStyle(color: AppTheme.primaryDark, fontWeight: FontWeight.w700, fontSize: 12),
                            items: _columns.map((c) => DropdownMenuItem(value: c.$1, child: Text(c.$2))).toList(),
                            onChanged: isLeader ? (newStatus) {
                              if (newStatus != null) {
                                ref.read(teamlyProvider.notifier).changeTaskStatus(liveTask, newStatus);
                                setDetailState(() {});
                              }
                            } : null,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (isLeader)
                        IconButton(
                          tooltip: 'Hapus Tugas',
                          icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.danger, size: 20),
                          onPressed: () {
                            ref.read(teamlyProvider.notifier).deleteTask(liveTask);
                            Navigator.pop(ctx);
                          },
                        ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, color: AppTheme.muted),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Title
                  TextField(
                    controller: titleCtrl,
                    readOnly: !isLeader,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.ink),
                    decoration: const InputDecoration(
                      hintText: 'Judul tugas...',
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                    ),
                    onSubmitted: (v) {
                      if (v.trim().isNotEmpty) {
                        ref.read(teamlyProvider.notifier).updateTask(liveTask.copyWith(title: v.trim()));
                      }
                    },
                  ),
                  const Divider(color: AppTheme.borderSubtle, height: 20),
                  // Description
                  const Text('Deskripsi Tugas', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.ink)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: descCtrl,
                    readOnly: !isLeader,
                    maxLines: 3,
                    style: const TextStyle(fontSize: 13, color: AppTheme.ink),
                    decoration: InputDecoration(
                      hintText: 'Tambahkan deskripsi lengkap tugas...',
                      filled: true,
                      fillColor: AppTheme.canvas,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppTheme.borderSubtle)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppTheme.borderSubtle)),
                    ),
                    onSubmitted: (v) {
                      ref.read(teamlyProvider.notifier).updateTask(liveTask.copyWith(description: v));
                    },
                  ),
                  const SizedBox(height: 18),
                  // Subtasks
                  Row(
                    children: [
                      const Text('Sub-tugas', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.ink)),
                      const Spacer(),
                      if (isLeader)
                        TextButton.icon(
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (dCtx) => AlertDialog(
                              backgroundColor: AppTheme.surface,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              title: const Text('Tambah Sub-tugas', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                              content: TextField(
                                controller: subtaskCtrl,
                                autofocus: true,
                                decoration: const InputDecoration(hintText: 'e.g. Buat unit test atau wireframe'),
                              ),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(dCtx), child: const Text('Batal')),
                                FilledButton(
                                  style: FilledButton.styleFrom(backgroundColor: AppTheme.primary),
                                  onPressed: () {
                                    ref.read(teamlyProvider.notifier).addSubtask(liveTask.id, subtaskCtrl.text);
                                    subtaskCtrl.clear();
                                    Navigator.pop(dCtx);
                                  },
                                  child: const Text('Tambah'),
                                ),
                              ],
                            ),
                          );
                        },
                        icon: const Icon(Icons.add_rounded, size: 16, color: AppTheme.primary),
                        label: const Text('Tambah Subtask', style: TextStyle(fontSize: 12, color: AppTheme.primaryDark, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                  if (liveTask.subtasks.isEmpty)
                    const Text('Belum ada sub-tugas.', style: TextStyle(fontSize: 12, color: AppTheme.muted))
                  else
                    ...liveTask.subtasks.map((st) => CheckboxListTile(
                          value: st.isDone,
                          dense: true,
                          activeColor: AppTheme.primary,
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            st.title,
                            style: TextStyle(
                              fontSize: 13,
                              color: st.isDone ? AppTheme.subtle : AppTheme.ink,
                              decoration: st.isDone ? TextDecoration.lineThrough : null,
                            ),
                          ),
                          onChanged: isLeader ? (_) {
                            ref.read(teamlyProvider.notifier).toggleSubtask(liveTask.id, st.id);
                          } : null,
                        )),
                  const Divider(color: AppTheme.borderSubtle, height: 24),
                  // Confluence / Google Docs Content
                  Row(
                    children: [
                      const Icon(Icons.description_rounded, color: Color(0xFF4285F4), size: 18),
                      const SizedBox(width: 8),
                      const Text('Dokumen Spesifikasi (Google Docs)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppTheme.ink)),
                      const Spacer(),
                      TextButton(
                        onPressed: () => _openGoogleDocs(
                          context,
                          'https://docs.google.com/document/create',
                        ),
                        child: const Text('Buka Template', style: TextStyle(color: AppTheme.primaryDark, fontSize: 11.5, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.canvas,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.borderSubtle),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.article_outlined, color: AppTheme.primary, size: 20),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Product Requirements & Scope',
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppTheme.ink),
                          ),
                        ),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppTheme.primaryBorder),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          ),
                          onPressed: () {
                            final projectDocs =
                                ref.read(teamlyProvider).currentDocs;
                            final url = liveTask.linkedDocs.isNotEmpty
                                ? liveTask.linkedDocs.first.url
                                : projectDocs.isNotEmpty
                                    ? projectDocs.first.url
                                    : 'https://docs.google.com/document/create';
                            _openGoogleDocs(context, url);
                          },
                          child: const Text('Open Doc', style: TextStyle(color: AppTheme.primaryDark, fontSize: 11, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ),
                  const Divider(color: AppTheme.borderSubtle, height: 24),
                  // Activity & Comments
                  const Text('Diskusi & Komentar', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppTheme.ink)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: commentCtrl,
                    style: const TextStyle(fontSize: 13, color: AppTheme.ink),
                    decoration: InputDecoration(
                      hintText: 'Tulis komentar atau update...',
                      filled: true,
                      fillColor: AppTheme.canvas,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppTheme.borderSubtle)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppTheme.borderSubtle)),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.send_rounded, color: AppTheme.primary, size: 18),
                        onPressed: () async {
                          final text = commentCtrl.text.trim();
                          if (text.isEmpty) return;
                          final error = await ref
                              .read(teamlyProvider.notifier)
                              .addComment(liveTask, text);
                          if (!ctx.mounted) return;
                          if (error == null) {
                            commentCtrl.clear();
                            setDetailState(() {});
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(error)),
                            );
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    children: [
                      _quickCommentChip('Siapa yang mengerjakan ini?', commentCtrl),
                      _quickCommentChip('Bisa minta info lebih lanjut?', commentCtrl),
                      _quickCommentChip('Update status hari ini...', commentCtrl),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Comments list
                  ...liveTask.comments.map((c) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 12,
                              backgroundColor: AppTheme.primaryLight,
                              child: Text(
                                c.author.isNotEmpty ? c.author[0] : 'U',
                                style: const TextStyle(color: AppTheme.primaryDark, fontSize: 11, fontWeight: FontWeight.w800),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppTheme.canvas,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppTheme.borderSubtle),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('${c.author} · ${c.time}', style: const TextStyle(color: AppTheme.muted, fontSize: 11)),
                                    const SizedBox(height: 2),
                                    Text(c.text, style: const TextStyle(fontSize: 12.5, color: AppTheme.ink)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      )),
                  const Divider(color: AppTheme.borderSubtle, height: 24),
                  // Details section
                  const Text('Detail Atribut', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppTheme.ink)),
                  const SizedBox(height: 8),
                  _buildDetailRow(
                    'Penanggung Jawab',
                    liveTask.assigneeName,
                    actionLabel: isLeader ? 'Tugaskan ke saya' : null,
                    onAction: isLeader ? () {
                      final me = ref.read(teamlyProvider).user?.name ?? 'Saya';
                      ref.read(teamlyProvider.notifier).updateTask(liveTask.copyWith(assigneeName: me));
                    } : null,
                  ),
                  _buildDetailRow('Prioritas', liveTask.priority.toUpperCase()),
                  _buildDetailRow('Deadline', liveTask.deadline ?? 'Belum ditentukan'),
                  _buildDetailRow('Reporter', liveTask.reporter),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {String? actionLabel, VoidCallback? onAction}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(width: 130, child: Text(label, style: const TextStyle(color: AppTheme.muted, fontSize: 12))),
          Expanded(child: Text(value, style: const TextStyle(color: AppTheme.ink, fontSize: 12.5, fontWeight: FontWeight.w600))),
          if (actionLabel != null)
            TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero, visualDensity: VisualDensity.compact),
              onPressed: onAction,
              child: Text(actionLabel, style: const TextStyle(color: AppTheme.primaryDark, fontSize: 11.5, fontWeight: FontWeight.w700)),
            ),
        ],
      ),
    );
  }

  Widget _quickCommentChip(String label, TextEditingController ctrl) {
    return ActionChip(
      backgroundColor: AppTheme.canvas,
      side: const BorderSide(color: AppTheme.borderSubtle),
      label: Text(label, style: const TextStyle(color: AppTheme.muted, fontSize: 11)),
      onPressed: () => ctrl.text = label,
    );
  }

  Widget _buildEmptyProjectState(BuildContext context, WidgetRef ref) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.folder_open_rounded, size: 54, color: AppTheme.subtle),
            SizedBox(height: 12),
            Text(
              'Belum ada project aktif',
              style: TextStyle(color: AppTheme.ink, fontSize: 16, fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 6),
            Text(
              'Buat project baru atau gunakan fitur Temukan Ide AI untuk mulai bekerja.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.muted, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
