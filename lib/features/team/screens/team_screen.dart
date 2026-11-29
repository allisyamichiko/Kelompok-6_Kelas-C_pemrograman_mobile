import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/state/teamly_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/teamly_models.dart';
import '../../../shared/widgets/teamly_illustrations.dart';
import '../../dashboard/screens/main_shell.dart';

class TeamScreen extends ConsumerWidget {
  const TeamScreen({super.key});

  static const _palette = [
    ('#6366F1', 'Indigo'),
    ('#059669', 'Emerald'),
    ('#D97706', 'Amber'),
    ('#0284C7', 'Blue'),
    ('#8B5CF6', 'Purple'),
    ('#EC4899', 'Pink'),
  ];

  Color _parseHex(String hex) {
    final clean = hex.replaceAll('#', '');
    return Color(int.tryParse('FF$clean', radix: 16) ?? 0xFFF97316);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(teamlyProvider);
    final project = state.currentProject;
    final members = state.currentMembers;
    final tasks = state.currentTasks;

    final scheduledTasks = tasks.where((t) => t.timeSlot.isNotEmpty).toList()
      ..sort((a, b) => a.timeSlot.compareTo(b.timeSlot));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Anggota Tim', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          if (project != null && state.isProjectLeader)
            IconButton(
              onPressed: () => _showAddMemberSheet(context, ref),
              icon: const Icon(Icons.person_add_alt_1_rounded),
              tooltip: 'Tambah Anggota',
            ),
        ],
      ),
      body: project == null
          ? const _EmptyTeamState()
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
                  decoration: BoxDecoration(
                    gradient: AppTheme.memberGradient,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.info.withValues(alpha: 0.18),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                state.isProjectLeader ? 'PROJECT LEADER' : 'PROJECT MEMBER',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  letterSpacing: 0.7,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              project.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 18,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${members.length} orang berkolaborasi untuk satu tujuan.',
                              style: const TextStyle(color: Colors.white70, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      const TeamlyTeamIllustration(size: 86),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Orang-orang di tim', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryLight,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        '${members.length} anggota',
                        style: const TextStyle(color: AppTheme.primaryDark, fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (members.isEmpty)
                  Container(
                    padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.borderSubtle),
                    ),
                    child: Column(
                      children: [
                        const TeamlyTeamIllustration(size: 104),
                        const SizedBox(height: 8),
                        const Text('Tim masih menunggu kolaborator', style: TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 5),
                        Text(
                          state.isProjectLeader
                              ? 'Tambahkan teman agar ide project ini segera bergerak.'
                              : 'Project leader akan menambahkan anggota tim di sini.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppTheme.muted, fontSize: 12.5, height: 1.4),
                        ),
                      ],
                    ),
                  )
                else
                  ...members.map((m) {
                    final activeTasks = tasks.where((t) => t.assigneeId == m.id && t.status != 'done').toList();
                    final totalHours = activeTasks.fold<double>(0, (sum, t) => sum + t.estimatedHours);
                    final avatarColor = _parseHex(m.colorHex);
                    final workloadRatio = (totalHours / 20).clamp(0.0, 1.0);

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.borderSubtle),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: avatarColor.withValues(alpha: 0.14),
                                child: Text(
                                  m.initials,
                                  style: TextStyle(color: avatarColor, fontWeight: FontWeight.w800, fontSize: 13),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(m.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                                    Text('${m.role} · ${m.email}',
                                        style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
                                  ],
                                ),
                              ),
                              if (state.isProjectLeader)
                                IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.muted, size: 20),
                                  onPressed: () {
                                    if (!ensureAuthenticated(context, ref, 'menghapus anggota tim')) {
                                      return;
                                    }
                                    ref.read(teamlyProvider.notifier).removeMember(m);
                                  },
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Beban Kerja: ${activeTasks.length} tugas aktif',
                                style: const TextStyle(fontSize: 12, color: AppTheme.muted),
                              ),
                              Text(
                                '${totalHours.toStringAsFixed(0)} jam',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                              value: workloadRatio,
                              minHeight: 6,
                              backgroundColor: AppTheme.canvas,
                              color: workloadRatio > 0.8 ? AppTheme.danger : AppTheme.primary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                const SizedBox(height: 20),
                const Text('Timeline Tugas Harian', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                if (scheduledTasks.isEmpty)
                  const Text('Belum ada jadwal tugas harian.', style: TextStyle(color: AppTheme.muted, fontSize: 13))
                else
                  ...scheduledTasks.map((t) => _TimelineRow(task: t)),
              ],
            ),
    );
  }

  void _showAddMemberSheet(BuildContext context, WidgetRef ref) {
    if (!ensureAuthenticated(context, ref, 'menambah anggota tim')) return;
    final projectName = ref.read(teamlyProvider).currentProject?.name ?? 'My Software Team';
    final emailCtrl = TextEditingController(text: 'nahdahfauziahchaidir85@gmail.com');
    final nameCtrl = TextEditingController();
    String selectedRole = 'Member';
    String selectedColor = _palette.first.$1;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppTheme.surface,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 4, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Add people to $projectName',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Search by name, enter an email, or paste a list',
                  style: TextStyle(color: AppTheme.muted, fontSize: 13),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Names or emails*',
                    hintText: 'e.g., Maria, maria@company.com',
                    prefixIcon: const Icon(Icons.mail_outline_rounded, size: 20),
                    suffixIcon: emailCtrl.text.isNotEmpty
                        ? Chip(
                            label: Text(
                              emailCtrl.text.split('@').first,
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                            ),
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                          )
                        : null,
                  ),
                  onChanged: (_) => setModalState(() {}),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama Lengkap (Opsional)',
                    hintText: 'e.g., Nahdah Fauziah',
                    prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'or add from',
                  style: TextStyle(color: AppTheme.muted, fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          emailCtrl.text = 'google.user@gmail.com';
                          setModalState(() {});
                        },
                        icon: const Icon(Icons.g_mobiledata_rounded, color: Colors.red, size: 20),
                        label: const Text('Google', style: TextStyle(fontSize: 12)),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          side: const BorderSide(color: AppTheme.borderSubtle),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          emailCtrl.text = 'slack.team@workspace.com';
                          setModalState(() {});
                        },
                        icon: const Icon(Icons.tag_rounded, color: Color(0xFFE01E5A), size: 16),
                        label: const Text('Slack', style: TextStyle(fontSize: 12)),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          side: const BorderSide(color: AppTheme.borderSubtle),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          emailCtrl.text = 'ms.user@outlook.com';
                          setModalState(() {});
                        },
                        icon: const Icon(Icons.window_rounded, color: Color(0xFF00A4EF), size: 16),
                        label: const Text('Microsoft', style: TextStyle(fontSize: 12)),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          side: const BorderSide(color: AppTheme.borderSubtle),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selectedRole,
                  decoration: const InputDecoration(labelText: 'Role*'),
                  items: const [
                    DropdownMenuItem(value: 'Member', child: Text('Member')),
                    DropdownMenuItem(value: 'Project Leader', child: Text('Project Leader')),
                  ],
                  onChanged: (v) => setModalState(() => selectedRole = v ?? 'Member'),
                ),
                const SizedBox(height: 12),
                const Text(
                  'This site is protected by reCAPTCHA and the Google Privacy Policy and Terms of Service apply.',
                  style: TextStyle(color: AppTheme.muted, fontSize: 11, height: 1.35),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Tautan undangan $projectName disalin ke clipboard!')),
                        );
                      },
                      icon: const Icon(Icons.link_rounded, size: 16),
                      label: const Text('Copy link'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        side: const BorderSide(color: AppTheme.borderStrong),
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF0052CC), // Jira blue
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () async {
                        final email = emailCtrl.text.trim();
                        if (email.isEmpty) return;
                        final name = nameCtrl.text.trim().isNotEmpty
                            ? nameCtrl.text.trim()
                            : email.split('@').first;
                        await ref.read(teamlyProvider.notifier).addMember(
                              name: name,
                              email: email,
                              colorHex: selectedColor,
                            );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Anggota $name ($selectedRole) berhasil ditambahkan!')),
                          );
                        }
                      },
                      child: const Text('Add', style: TextStyle(fontWeight: FontWeight.w700)),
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
}

class _EmptyTeamState extends StatelessWidget {
  const _EmptyTeamState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TeamlyTeamIllustration(size: 144),
            SizedBox(height: 16),
            Text(
              'Ruang timmu masih kosong',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            SizedBox(height: 7),
            Text(
              'Buat atau pilih project dari Beranda untuk mulai membangun tim bersama.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.muted, fontSize: 13, height: 1.45),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.task});
  final TaskModel task;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.primaryLight,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              task.timeSlot,
              style: const TextStyle(color: AppTheme.primaryDark, fontWeight: FontWeight.w700, fontSize: 12),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(task.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                Text('${task.assigneeName} · ${TeamlyNotifier.statusLabel(task.status)}',
                    style: const TextStyle(fontSize: 11.5, color: AppTheme.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
