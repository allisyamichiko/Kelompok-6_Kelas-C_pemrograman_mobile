import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/state/teamly_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/teamly_models.dart';
import '../../../shared/widgets/teamly_illustrations.dart';
import '../../dashboard/screens/main_shell.dart';

class ProjectsScreen extends ConsumerWidget {
  const ProjectsScreen({super.key, this.onProjectSelected});

  final VoidCallback? onProjectSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(teamlyProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Project Saya',
            style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          if (state.isProjectLeader)
            IconButton(
              tooltip: 'Buat project',
              onPressed: () => _showCreateProjectSheet(context, ref),
              icon: const Icon(Icons.add_circle_outline_rounded),
            ),
          const SizedBox(width: 6),
        ],
      ),
      body: RefreshIndicator(
        color: AppTheme.primary,
        onRefresh: () =>
            ref.read(teamlyProvider.notifier).syncProjectsFromBackend(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primary.withValues(alpha: 0.18),
                    blurRadius: 18,
                    offset: const Offset(0, 7),
                  ),
                ],
              ),
              child: const Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Semua ide, satu tempat',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w800)),
                        SizedBox(height: 6),
                        Text(
                            'Pilih project untuk melihat progres dan mengatur kolaborasi tim.',
                            style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                height: 1.4)),
                      ],
                    ),
                  ),
                  SizedBox(width: 8),
                  TeamlyHeroIllustration(size: 76, onDark: true),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Workspace',
                    style:
                        TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                Text('${state.projects.length} project',
                    style:
                        const TextStyle(color: AppTheme.muted, fontSize: 12)),
              ],
            ),
            const SizedBox(height: 12),
            if (state.projects.isEmpty)
              _EmptyProjectsCard(
                  onCreate: state.isProjectLeader
                      ? () => _showCreateProjectSheet(context, ref)
                      : null)
            else
              ...state.projects.map((project) {
                final tasks = state.allTasks
                    .where((task) => task.projectId == project.id)
                    .toList();
                final members = state.allMembers
                    .where((member) => member.projectId == project.id)
                    .length;
                final completed =
                    tasks.where((task) => task.status == 'done').length;
                final isActive = project.id == state.currentProject?.id;
                final canDelete = state.user != null
                    ? project.ownerId == state.user!.id
                    : isActive && state.isProjectLeader;
                return _ProjectCard(
                  project: project,
                  isActive: isActive,
                  members: members,
                  taskCount: tasks.length,
                  progress: tasks.isEmpty ? 0 : completed / tasks.length,
                  canDelete: canDelete,
                  onTap: () async {
                    await ref
                        .read(teamlyProvider.notifier)
                        .selectProject(project.id);
                    onProjectSelected?.call();
                  },
                  onDelete: () => _confirmDelete(context, ref, project),
                );
              }),
          ],
        ),
      ),
    );
  }

  Future<void> _showCreateProjectSheet(
      BuildContext context, WidgetRef ref) async {
    if (!ensureAuthenticated(context, ref, 'membuat project baru')) return;
    if (!ref.read(teamlyProvider).isProjectLeader) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Hanya Project Manager yang dapat membuat project.')),
      );
      return;
    }
    var projectName = '';
    var description = '';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppTheme.surface,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 4, 20, MediaQuery.of(sheetContext).viewInsets.bottom + 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Buat Project Baru',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              TextField(
                onChanged: (value) => projectName = value,
                autofocus: true,
                decoration: const InputDecoration(
                    labelText: 'Nama project',
                    hintText: 'Contoh: Aplikasi Kasir Kampus'),
              ),
              const SizedBox(height: 10),
              TextField(
                onChanged: (value) => description = value,
                minLines: 2,
                maxLines: 3,
                decoration: const InputDecoration(
                    labelText: 'Deskripsi',
                    hintText: 'Apa yang ingin dibangun tim?'),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () async {
                  final name = projectName.trim();
                  if (name.isEmpty) {
                    ScaffoldMessenger.of(sheetContext).showSnackBar(
                      const SnackBar(
                          content: Text('Nama project wajib diisi.')),
                    );
                    return;
                  }
                  await ref.read(teamlyProvider.notifier).createProject(
                        name: name,
                        description: description.trim(),
                      );
                  if (!sheetContext.mounted) return;
                  Navigator.pop(sheetContext);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text(
                            'Project "$name" berhasil dibuat. Anda menjadi Project Manager.')),
                  );
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Buat Project',
                    style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, ProjectModel project) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus project?'),
        content: Text(
            'Project "${project.name}" dan tugas di dalamnya akan dihapus.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (shouldDelete == true) {
      await ref.read(teamlyProvider.notifier).deleteProject(project.id);
    }
  }
}

class _EmptyProjectsCard extends StatelessWidget {
  const _EmptyProjectsCard({required this.onCreate});

  final VoidCallback? onCreate;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        children: [
          const TeamlyHeroIllustration(size: 100, onDark: false),
          const SizedBox(height: 8),
          const Text('Belum ada project',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 5),
          const Text(
            'Mulai workspace baru atau temukan inspirasi ide untuk timmu.',
            textAlign: TextAlign.center,
            style:
                TextStyle(color: AppTheme.muted, fontSize: 12.5, height: 1.45),
          ),
          const SizedBox(height: 14),
          if (onCreate != null)
            OutlinedButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Buat Project Pertama'),
            ),
        ],
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({
    required this.project,
    required this.isActive,
    required this.members,
    required this.taskCount,
    required this.progress,
    required this.canDelete,
    required this.onTap,
    required this.onDelete,
  });

  final ProjectModel project;
  final bool isActive;
  final int members;
  final int taskCount;
  final double progress;
  final bool canDelete;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final accent = isActive ? AppTheme.primary : AppTheme.info;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(13)),
                    child: Icon(Icons.folder_copy_rounded, color: accent),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(project.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 14)),
                        if (project.description.isNotEmpty)
                          Text(project.description,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: AppTheme.muted, fontSize: 11.5)),
                      ],
                    ),
                  ),
                  if (isActive)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                          color: AppTheme.primaryLight,
                          borderRadius: BorderRadius.circular(99)),
                      child: const Text('Aktif',
                          style: TextStyle(
                              color: AppTheme.primaryDark,
                              fontSize: 10,
                              fontWeight: FontWeight.w700)),
                    ),
                  if (canDelete)
                    IconButton(
                      tooltip: 'Hapus project',
                      visualDensity: VisualDensity.compact,
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline_rounded,
                          color: AppTheme.muted, size: 20),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _ProjectMetric(
                      icon: Icons.groups_rounded, label: '$members anggota'),
                  const SizedBox(width: 14),
                  _ProjectMetric(
                      icon: Icons.checklist_rounded, label: '$taskCount tugas'),
                  const Spacer(),
                  Text('${(progress * 100).round()}%',
                      style: TextStyle(
                          color: accent,
                          fontSize: 12,
                          fontWeight: FontWeight.w800)),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: AppTheme.canvas,
                  color: accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProjectMetric extends StatelessWidget {
  const _ProjectMetric({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppTheme.muted),
          const SizedBox(width: 4),
          Text(label,
              style: const TextStyle(color: AppTheme.muted, fontSize: 11)),
        ],
      );
}
