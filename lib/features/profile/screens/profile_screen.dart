import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/config/app_config.dart';
import '../../../core/state/teamly_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/teamly_illustrations.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(teamlyProvider);
    final user = state.user;
    final tasks = state.myAssignedTasks;
    final completed = tasks.where((task) => task.status == 'done').length;
    final project = state.currentProject;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primary.withValues(alpha: 0.2),
                  blurRadius: 18,
                  offset: const Offset(0, 7),
                ),
              ],
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  child: Text(
                    user == null || user.name.isEmpty ? 'G' : user.name[0].toUpperCase(),
                    style: const TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.name ?? 'Mode Guest',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user?.email ?? 'Masuk untuk menyinkronkan project',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      if (!state.isGuest) ...[
                        const SizedBox(height: 8),
                        Text(
                          state.isProjectLeader
                              ? 'Project Manager'
                              : (state.currentUserMember?.role ??
                                  state.user?.role ??
                                  'Team Member'),
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ],
                  ),
                ),
                const TeamlyHeroIllustration(size: 58, onDark: true),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (state.isGuest)
            FilledButton.icon(
              onPressed: () => context.push('/auth?mode=login'),
              icon: const Icon(Icons.login_rounded),
              label: const Text('Masuk atau Daftar Akun'),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primary,
                minimumSize: const Size.fromHeight(48),
              ),
            )
          else ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppTheme.borderSubtle),
              ),
              child: Row(
                children: [
                  Expanded(child: _ProfileStat(value: '$completed', label: 'Selesai')),
                  Container(width: 1, height: 38, color: AppTheme.borderSubtle),
                  Expanded(child: _ProfileStat(value: '${tasks.length}', label: 'Tugas saya')),
                  Container(width: 1, height: 38, color: AppTheme.borderSubtle),
                  Expanded(child: _ProfileStat(value: '${state.unreadNotificationCount}', label: 'Belum dibaca')),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Text('Akun & Project', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 10),
            if (project != null)
              _ProfileAction(
                icon: Icons.groups_rounded,
                title: 'Kelola anggota tim',
                subtitle: project.name,
                onTap: () => context.push('/team'),
              ),
            _ProfileAction(
              icon: Icons.dns_outlined,
              title: 'Alamat backend',
              subtitle: AppConfig.apiBaseUrl,
              onTap: () => _editServerUrl(context, ref),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                await ref.read(teamlyProvider.notifier).logout();
                if (context.mounted) context.go('/auth?mode=login');
              },
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Keluar dari Akun'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.danger,
                side: const BorderSide(color: Color(0xFFFECACA)),
                minimumSize: const Size.fromHeight(48),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _editServerUrl(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController(text: AppConfig.apiBaseUrl);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Alamat Backend'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(hintText: 'http://10.0.2.2:8000'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Batal')),
          FilledButton(
            onPressed: () async {
              await ref.read(teamlyProvider.notifier).setServerUrl(controller.text);
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();
  }
}

class _ProfileAction extends StatelessWidget {
  const _ProfileAction({required this.icon, required this.title, required this.subtitle, required this.onTap});

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: AppTheme.primaryLight,
          child: Icon(icon, color: AppTheme.primaryDark, size: 19),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        subtitle: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: const Icon(Icons.chevron_right_rounded),
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 3),
        Text(label, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.muted, fontSize: 10.5)),
      ],
    );
  }
}
