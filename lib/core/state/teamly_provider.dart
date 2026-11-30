import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_config.dart';
import '../network/api_client.dart';
import '../storage/token_storage.dart';
import '../storage/teamly_local_database.dart';
import '../../features/auth/repositories/auth_repository.dart';
import '../../features/projects/repositories/project_repository.dart';
import '../../features/tasks/repositories/task_repository.dart';
import '../../features/team/repositories/team_repository.dart';
import '../../features/ai_assistant/repositories/ai_repository.dart';
import '../../shared/models/teamly_models.dart';

final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());
final teamlyLocalDatabaseProvider = Provider<TeamlyLocalDatabase>(
  (ref) => SqliteTeamlyLocalDatabase(),
);
final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(tokenStorage: ref.watch(tokenStorageProvider)),
);
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(
    ref.watch(apiClientProvider),
    ref.watch(tokenStorageProvider),
    localDatabase: ref.watch(teamlyLocalDatabaseProvider),
  ),
);
final projectRepositoryProvider = Provider<ProjectRepository>(
  (ref) => ProjectRepository(ref.watch(apiClientProvider)),
);
final taskRepositoryProvider = Provider<TaskRepository>(
  (ref) => TaskRepository(ref.watch(apiClientProvider)),
);
final teamRepositoryProvider = Provider<TeamRepository>(
  (ref) => TeamRepository(ref.watch(apiClientProvider)),
);
final aiRepositoryProvider = Provider<AiRepository>(
  (ref) => AiRepository(ref.watch(apiClientProvider)),
);

class ChatMessage {
  const ChatMessage({
    required this.text,
    required this.isUser,
    this.provider,
  });
  final String text;
  final bool isUser;
  final String? provider;
}

class TeamlyState {
  const TeamlyState({
    this.initialized = false,
    this.token,
    this.user,
    this.projects = const [],
    this.activeProjectId,
    this.allTasks = const [],
    this.allMembers = const [],
    this.allDocs = const [],
    this.notifications = const [],
    this.chatMessages = const [],
    this.isLoading = false,
    this.simulatedRole = 'leader',
  });

  final bool initialized;
  final String? token;
  final UserModel? user;
  final List<ProjectModel> projects;
  final int? activeProjectId;
  final List<TaskModel> allTasks;
  final List<MemberModel> allMembers;
  final List<ProjectDocModel> allDocs;
  final List<NotificationItem> notifications;
  final List<ChatMessage> chatMessages;
  final bool isLoading;
  final String simulatedRole; // 'leader' | 'member' for demo preview

  bool get isGuest => token == null || token!.isEmpty || user == null;
  bool get isRealJwt =>
      token != null &&
      token!.isNotEmpty &&
      !token!.startsWith('admin_token_') &&
      !token!.startsWith('local_');
  bool get isDemoSession => token?.startsWith('local_demo_') ?? false;
  bool get isLocalAccountSession =>
      token?.startsWith('local_account_') ?? false;

  ProjectModel? get currentProject {
    if (projects.isEmpty) return null;
    if (activeProjectId != null) {
      for (final p in projects) {
        if (p.id == activeProjectId) return p;
      }
    }
    return projects.first;
  }

  bool get isProjectLeader {
    final project = currentProject;
    if (project == null) {
      return user == null
          ? simulatedRole == 'leader'
          : _isManagerRole(user!.role);
    }
    if (user != null) {
      if (project.ownerId != 0) return project.ownerId == user!.id;

      for (final member in currentMembers) {
        final isCurrentUser = member.userId == user!.id ||
            member.email.toLowerCase() == user!.email.toLowerCase();
        if (isCurrentUser) {
          final role = member.role.toLowerCase();
          return _isManagerRole(role);
        }
      }
      return false;
    }
    return simulatedRole == 'leader';
  }

  static bool _isManagerRole(String role) {
    final normalized = role.toLowerCase();
    return normalized.contains('leader') ||
        normalized.contains('owner') ||
        normalized.contains('ketua') ||
        normalized.contains('manager') ||
        normalized.contains('manajer');
  }

  MemberModel? get currentUserMember {
    final members = currentMembers;
    if (members.isEmpty) return null;
    if (user != null) {
      for (final m in members) {
        if (m.userId == user!.id ||
            m.email.toLowerCase() == user!.email.toLowerCase()) {
          return m;
        }
      }
    }
    if (!isProjectLeader) {
      for (final m in members) {
        if (!_isManagerRole(m.role)) {
          return m;
        }
      }
      return members.last;
    }
    return members.first;
  }

  List<TaskModel> get myAssignedTasks {
    final me = currentUserMember;
    if (me == null) return currentTasks;
    return currentTasks.where((t) => t.assigneeId == me.id).toList();
  }

  List<TaskModel> get currentTasks {
    final p = currentProject;
    if (p == null) return const [];
    return allTasks.where((t) => t.projectId == p.id).toList();
  }

  List<MemberModel> get currentMembers {
    final p = currentProject;
    if (p == null) return const [];
    return allMembers.where((m) => m.projectId == p.id).toList();
  }

  List<ProjectDocModel> get currentDocs {
    final p = currentProject;
    if (p == null) return const [];
    return allDocs.where((d) => d.projectId == p.id).toList();
  }

  int get unreadNotificationCount =>
      notifications.where((n) => n.unread).length;

  TeamlyState copyWith({
    bool? initialized,
    String? token,
    bool clearToken = false,
    UserModel? user,
    bool clearUser = false,
    List<ProjectModel>? projects,
    int? activeProjectId,
    bool clearActiveProject = false,
    List<TaskModel>? allTasks,
    List<MemberModel>? allMembers,
    List<ProjectDocModel>? allDocs,
    List<NotificationItem>? notifications,
    List<ChatMessage>? chatMessages,
    bool? isLoading,
    String? simulatedRole,
  }) =>
      TeamlyState(
        initialized: initialized ?? this.initialized,
        token: clearToken ? null : (token ?? this.token),
        user: clearUser ? null : (user ?? this.user),
        projects: projects ?? this.projects,
        activeProjectId: clearActiveProject
            ? null
            : (activeProjectId ?? this.activeProjectId),
        allTasks: allTasks ?? this.allTasks,
        allMembers: allMembers ?? this.allMembers,
        allDocs: allDocs ?? this.allDocs,
        notifications: notifications ?? this.notifications,
        chatMessages: chatMessages ?? this.chatMessages,
        isLoading: isLoading ?? this.isLoading,
        simulatedRole: simulatedRole ?? this.simulatedRole,
      );
}

class TeamlyNotifier extends StateNotifier<TeamlyState> {
  TeamlyNotifier(this._ref) : super(const TeamlyState()) {
    _bootstrap();
  }

  final Ref _ref;
  WebSocket? _ws;
  Timer? _syncTimer;

  AuthRepository get _authRepo => _ref.read(authRepositoryProvider);
  ProjectRepository get _projectRepo => _ref.read(projectRepositoryProvider);
  TaskRepository get _taskRepo => _ref.read(taskRepositoryProvider);
  TeamRepository get _teamRepo => _ref.read(teamRepositoryProvider);
  AiRepository get _aiRepo => _ref.read(aiRepositoryProvider);
  TokenStorage get _storage => _ref.read(tokenStorageProvider);
  TeamlyLocalDatabase get _localDatabase =>
      _ref.read(teamlyLocalDatabaseProvider);

  @override
  void dispose() {
    _stopRealtime();
    super.dispose();
  }

  void _stopRealtime() {
    _syncTimer?.cancel();
    _syncTimer = null;
    _ws?.close();
    _ws = null;
  }

  Future<void> _startRealtime(int projectId) async {
    _stopRealtime();
    if (!state.isRealJwt) return;

    _syncTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (state.isRealJwt) {
        syncProjectsFromBackend(silent: true);
      }
    });

    if (kIsWeb) return;
    try {
      final wsUrl = '${AppConfig.wsBaseUrl}/ws/projects/$projectId';
      _ws = await WebSocket.connect(wsUrl);
      _ws?.listen(
        (_) {
          if (state.activeProjectId == projectId) {
            loadProjectData(projectId);
          }
        },
        onError: (_) {},
        onDone: () {},
      );
    } catch (_) {}
  }

  void toggleSimulatedRole() {
    final next = state.simulatedRole == 'leader' ? 'member' : 'leader';
    state = state.copyWith(simulatedRole: next);
  }

  Future<void> setServerUrl(String url) async {
    AppConfig.setOverrideBaseUrl(url);
    await _storage.saveApiBaseUrl(AppConfig.apiBaseUrl);
  }

  Future<void> _bootstrap() async {
    try {
      final savedUrl = await _storage.readApiBaseUrl();
      if (savedUrl != null && savedUrl.isNotEmpty) {
        AppConfig.setOverrideBaseUrl(savedUrl);
      }
      final token = await _authRepo.readToken();
      final cachedUserMap = await _authRepo.readCachedUser();

      UserModel? user =
          cachedUserMap != null ? UserModel.fromJson(cachedUserMap) : null;

      // Guest mode (no token) or no user → always start with empty workspace
      final hasRealSession = token != null &&
          token.isNotEmpty &&
          !token.startsWith('admin_token_') &&
          !token.startsWith('local_');
      final hasDemoSession = token?.startsWith('local_demo_') ?? false;
      final hasLocalAccountSession =
          token?.startsWith('local_account_') ?? false;

      var projects = <ProjectModel>[];
      var tasks = <TaskModel>[];
      var members = <MemberModel>[];
      var docs = <ProjectDocModel>[];
      var notifications = _defaultNotifications();
      int? activePid;

      if (hasRealSession || hasDemoSession || hasLocalAccountSession) {
        final cache = hasDemoSession
            ? await _localDatabase.readDemoWorkspace()
            : hasLocalAccountSession && user != null
                ? await _localDatabase.readLocalWorkspace(user.id)
                : await _storage.readWorkspaceCache();
        if (cache != null) {
          projects = (cache['projects'] as List?)
                  ?.whereType<Map<String, dynamic>>()
                  .map(ProjectModel.fromJson)
                  .toList() ??
              [];
          tasks = (cache['tasks'] as List?)
                  ?.whereType<Map<String, dynamic>>()
                  .map(TaskModel.fromJson)
                  .toList() ??
              [];
          members = (cache['members'] as List?)
                  ?.whereType<Map<String, dynamic>>()
                  .map(MemberModel.fromJson)
                  .toList() ??
              [];
          docs = (cache['docs'] as List?)
                  ?.whereType<Map<String, dynamic>>()
                  .map(ProjectDocModel.fromJson)
                  .toList() ??
              [];
          if (cache['notifications'] is List) {
            notifications = (cache['notifications'] as List)
                .whereType<Map<String, dynamic>>()
                .map(NotificationItem.fromJson)
                .toList();
          }
          activePid = (cache['active_project_id'] as num?)?.toInt();
        }
      }

      state = state.copyWith(
        initialized: true,
        token: token,
        user: user,
        projects: projects,
        allTasks: tasks,
        allMembers: members,
        allDocs: docs,
        notifications: notifications,
        activeProjectId:
            activePid ?? (projects.isNotEmpty ? projects.first.id : null),
      );

      if (hasRealSession) {
        try {
          final freshUser = await _authRepo.me();
          state = state.copyWith(user: freshUser);
          await syncProjectsFromBackend();
        } catch (e) {
          final msg = ApiClient.errorMessage(e, '');
          if (msg.contains('401')) {
            await logout();
          }
        }
      }
    } catch (_) {
      state = state.copyWith(
          initialized: true, notifications: _defaultNotifications());
    }
  }

  Future<void> _persistCache() async {
    final workspace = {
      'projects': state.projects.map((p) => p.toJson()).toList(),
      'tasks': state.allTasks.map((t) => t.toJson()).toList(),
      'members': state.allMembers.map((m) => m.toJson()).toList(),
      'docs': state.allDocs.map((d) => d.toJson()).toList(),
      'notifications': state.notifications.map((n) => n.toJson()).toList(),
      'active_project_id': state.activeProjectId,
    };
    if (state.isDemoSession) {
      await _localDatabase.saveDemoWorkspace(workspace);
    } else if (state.isLocalAccountSession && state.user != null) {
      await _localDatabase.saveLocalWorkspace(state.user!.id, workspace);
    } else {
      await _storage.saveWorkspaceCache(workspace);
    }
  }

  Future<String?> loadDemoData() async {
    if (!state.isGuest) {
      return 'Data demo hanya dapat dimuat dalam mode Guest.';
    }

    final demoProjects = [
      const ProjectModel(
        id: 1,
        name: 'KantinGo — Pre-Order Kantin Kampus',
        description:
            'Aplikasi pre-order makanan kantin kampus untuk memangkas waktu antre saat jam istirahat kuliah.',
        deadline: '2026-12-15',
        theme: 'blue_campus',
      ),
      const ProjectModel(
        id: 2,
        name: 'KasKu — Transparansi Kas Mahasiswa',
        description:
            'Platform pencatatan iuran kas organisasi mahasiswa dengan bukti digital terverifikasi.',
        deadline: '2026-12-30',
        theme: 'purple_cooking',
      ),
    ];

    final demoMembers = [
      const MemberModel(
        id: 1,
        projectId: 1,
        name: 'Nadia Putri',
        role: 'UI/UX Designer & Dokumen',
        email: 'nadia@kampus.ac.id',
        colorHex: '#6366F1',
      ),
      const MemberModel(
        id: 2,
        projectId: 1,
        name: 'Rizky Pratama',
        role: 'Backend & Database Engineer',
        email: 'rizky@kampus.ac.id',
        colorHex: '#059669',
      ),
      const MemberModel(
        id: 3,
        projectId: 1,
        name: 'Fajar Ramadhan',
        role: 'Frontend Developer',
        email: 'fajar@kampus.ac.id',
        colorHex: '#D97706',
      ),
      const MemberModel(
        id: 4,
        projectId: 2,
        name: 'Budi Santoso',
        role: 'Fullstack Developer',
        email: 'budi@kampus.ac.id',
        colorHex: '#8B5CF6',
      ),
      const MemberModel(
        id: 5,
        projectId: 2,
        name: 'Siti Rahma',
        role: 'UI/UX & Tester',
        email: 'siti@kampus.ac.id',
        colorHex: '#EC4899',
      ),
    ];

    final demoTasks = [
      const TaskModel(
        id: 't1',
        projectId: 1,
        title: 'Rancang wireframe katalog kantin & nomor antrean',
        description:
            'Wireframe responsif untuk katalog kantin dan nomor antrean.',
        status: 'done',
        priority: 'medium',
        assigneeId: 1,
        assigneeName: 'Nadia Putri',
        deadline: '2026-11-18',
        estimatedHours: 5,
        category: 'UI/UX',
        timeSlot: '08.30',
        comments: [
          TaskComment(
            id: 'c1',
            author: 'Nadia Putri',
            role: 'UI/UX',
            text: 'Wireframe v1 sudah selesai dan diunggah ke Figma.',
            time: '2 hari lalu',
          ),
        ],
      ),
      const TaskModel(
        id: 't2',
        projectId: 1,
        title: 'Implementasi API katalog menu & autentikasi JWT',
        description: 'Endpoint menu, stok real-time, dan akun pengguna.',
        status: 'doing',
        priority: 'high',
        assigneeId: 2,
        assigneeName: 'Rizky Pratama',
        deadline: '2026-11-20',
        estimatedHours: 8,
        category: 'Backend',
        timeSlot: '10.30',
      ),
      const TaskModel(
        id: 't3',
        projectId: 1,
        title: 'Desain skema basis data pesanan & transaksi',
        description:
            'Relasi tabel mahasiswa, pesanan, menu, dan detail transaksi.',
        status: 'done',
        priority: 'high',
        assigneeId: 2,
        assigneeName: 'Rizky Pratama',
        deadline: '2026-11-21',
        estimatedHours: 6,
        category: 'Database',
        timeSlot: '13.00',
      ),
      const TaskModel(
        id: 't4',
        projectId: 1,
        title: 'Integrasi frontend pemesanan dengan REST API',
        description: 'Tampilan keranjang, checkout pesanan, dan nomor antrean.',
        status: 'review',
        priority: 'high',
        assigneeId: 3,
        assigneeName: 'Fajar Ramadhan',
        deadline: '2026-12-05',
        estimatedHours: 8,
        category: 'Frontend',
        timeSlot: '15.30',
      ),
      const TaskModel(
        id: 't5',
        projectId: 1,
        title: 'Pengujian fungsionalitas & bab laporan tugas',
        description:
            'Uji alur checkout dan tulis bab pengujian untuk laporan tugas.',
        status: 'todo',
        priority: 'medium',
        assigneeId: 1,
        assigneeName: 'Nadia Putri',
        deadline: '2026-12-10',
        estimatedHours: 6,
        category: 'Laporan',
        timeSlot: '17.00',
      ),
      const TaskModel(
        id: 't6',
        projectId: 2,
        title: 'Setup arsitektur project & skema kas iuran',
        description:
            'Struktur tabel kas, pencatatan transaksi masuk dan keluar.',
        status: 'done',
        priority: 'high',
        assigneeId: 4,
        assigneeName: 'Budi Santoso',
        deadline: '2026-11-15',
        estimatedHours: 8,
        category: 'Backend',
        timeSlot: '09.00',
      ),
      const TaskModel(
        id: 't7',
        projectId: 2,
        title: 'Desain UI form upload bukti transfer kas',
        description: 'Form upload bukti transfer dengan preview gambar.',
        status: 'doing',
        priority: 'medium',
        assigneeId: 5,
        assigneeName: 'Siti Rahma',
        deadline: '2026-12-08',
        estimatedHours: 5,
        category: 'Frontend',
        timeSlot: '14.00',
      ),
    ];

    final demoDocs = [
      const ProjectDocModel(
        id: 'd1',
        projectId: 1,
        title: 'Product requirements',
        url:
            'https://docs.google.com/document/d/1BxiMVs0XRA5nFMdKvBdBZjgmUUqptlbs74OgvE2upms/edit?usp=sharing',
        author: 'nahda',
        updatedAt: '30 minutes ago',
        type: 'google_doc',
      ),
      const ProjectDocModel(
        id: 'd2',
        projectId: 1,
        title: 'Software Architecture & Database Specs',
        url: 'https://docs.google.com/document/create',
        author: 'Rizky Pratama',
        updatedAt: '2 hari lalu',
        type: 'google_doc',
      ),
    ];

    state = state.copyWith(
      projects: demoProjects,
      allMembers: demoMembers,
      allTasks: demoTasks,
      allDocs: demoDocs,
      activeProjectId: 1,
      notifications: _defaultNotifications(),
    );
    await _persistCache();
    return null;
  }

  Future<void> setAuthenticatedSession(String token, UserModel user) async {
    final isDemoSession = token.startsWith('local_demo_');
    final isLocalAccountSession = token.startsWith('local_account_');
    final cachedWorkspace = isDemoSession
        ? await _localDatabase.readDemoWorkspace()
        : isLocalAccountSession
            ? await _localDatabase.readLocalWorkspace(user.id)
            : null;
    final workspace = cachedWorkspace ??
        (isDemoSession
            ? _defaultDemoWorkspace()
            : {
                'projects': <Map<String, dynamic>>[],
                'tasks': <Map<String, dynamic>>[],
                'members': <Map<String, dynamic>>[],
                'docs': <Map<String, dynamic>>[],
                'notifications': <Map<String, dynamic>>[],
              });
    final hasLocalWorkspace = isDemoSession || isLocalAccountSession;
    final projects = (workspace['projects'] as List)
        .whereType<Map<String, dynamic>>()
        .map(ProjectModel.fromJson)
        .toList();
    final tasks = (workspace['tasks'] as List)
        .whereType<Map<String, dynamic>>()
        .map(TaskModel.fromJson)
        .toList();
    final members = (workspace['members'] as List)
        .whereType<Map<String, dynamic>>()
        .map(MemberModel.fromJson)
        .toList();
    final docs = (workspace['docs'] as List)
        .whereType<Map<String, dynamic>>()
        .map(ProjectDocModel.fromJson)
        .toList();
    final notifications = (workspace['notifications'] as List)
        .whereType<Map<String, dynamic>>()
        .map(NotificationItem.fromJson)
        .toList();
    final activeProjectId =
        (workspace['active_project_id'] as num?)?.toInt();

    state = TeamlyState(
      initialized: true,
      token: token,
      user: user,
      projects: hasLocalWorkspace ? projects : const [],
      activeProjectId: hasLocalWorkspace ? activeProjectId : null,
      allTasks: hasLocalWorkspace ? tasks : const [],
      allMembers: hasLocalWorkspace ? members : const [],
      allDocs: hasLocalWorkspace ? docs : const [],
      notifications:
          hasLocalWorkspace ? notifications : _defaultNotifications(),
    );
    if (!isDemoSession && !isLocalAccountSession) {
      await _storage.clearWorkspaceCache();
    }
    await _authRepo.saveLocalSession(token, user);
    if (isDemoSession && cachedWorkspace == null) {
      await _persistCache();
    }
    if (state.isRealJwt) {
      await syncProjectsFromBackend();
    }
  }

  Map<String, dynamic> _defaultDemoWorkspace() {
    const project = ProjectModel(
      id: 1,
      name: 'Teamly Demo Project',
      description:
          'Workspace demo bersama untuk mengelola tugas dan kolaborasi tim.',
      ownerId: 2,
      theme: 'blue_campus',
    );
    const members = [
      MemberModel(
        id: 2,
        projectId: 1,
        userId: 2,
        name: 'Admin Teamly',
        email: 'admin@teamly.com',
        role: 'Project Manager',
        colorHex: '#F97316',
      ),
      MemberModel(
        id: 1,
        projectId: 1,
        userId: 1,
        name: 'Nahda Fauziah Chaidir',
        email: 'nafaucha@gmail.com',
        role: 'Frontend Developer',
        colorHex: '#0284C7',
      ),
    ];
    const tasks = [
      TaskModel(
        id: 'demo_task_1',
        projectId: 1,
        title: 'Bangun tampilan utama aplikasi',
        description:
            'Implementasikan halaman utama berdasarkan rancangan UI/UX.',
        status: 'doing',
        priority: 'high',
        assigneeId: 1,
        assigneeName: 'Nahda Fauziah Chaidir',
        category: 'Frontend Developer',
        estimatedHours: 6,
      ),
      TaskModel(
        id: 'demo_task_2',
        projectId: 1,
        title: 'Susun rencana kerja dan pembagian tugas',
        description:
            'Tentukan prioritas sprint, tenggat waktu, dan koordinasi tim.',
        status: 'todo',
        priority: 'medium',
        assigneeId: 2,
        assigneeName: 'Admin Teamly',
        category: 'Project Manager',
        estimatedHours: 3,
      ),
    ];
    return {
      'projects': [project.toJson()],
      'tasks': tasks.map((task) => task.toJson()).toList(),
      'members': members.map((member) => member.toJson()).toList(),
      'docs': <Map<String, dynamic>>[],
      'notifications':
          _defaultNotifications().map((item) => item.toJson()).toList(),
      'active_project_id': project.id,
    };
  }

  Future<void> logout() async {
    _stopRealtime();
    state = TeamlyState(
      initialized: true,
      notifications: _defaultNotifications(),
    );
    await _authRepo.logout();
    await _storage.clearWorkspaceCache();
  }

  Future<void> syncProjectsFromBackend({bool silent = false}) async {
    if (!state.isRealJwt) return;
    try {
      if (!silent) state = state.copyWith(isLoading: true);
      final remoteProjects = await _projectRepo.getProjects();
      if (!state.isRealJwt) return;
      int? activePid = state.activeProjectId;
      if (remoteProjects.isNotEmpty &&
          (activePid == null ||
              !remoteProjects.any((p) => p.id == activePid))) {
        activePid = remoteProjects.first.id;
      } else if (remoteProjects.isEmpty) {
        activePid = null;
      }
      state = state.copyWith(
        projects: remoteProjects,
        activeProjectId: activePid,
        clearActiveProject: activePid == null,
        isLoading: false,
      );
      if (activePid != null) {
        await loadProjectData(activePid);
        if (_ws == null) {
          await _startRealtime(activePid);
        }
      }
      await _persistCache();
    } catch (_) {
      if (!silent) state = state.copyWith(isLoading: false);
    }
  }

  Future<void> loadProjectData(int projectId) async {
    if (!state.isRealJwt) return;
    try {
      final results = await Future.wait([
        _teamRepo.getMembers(projectId),
        _taskRepo.getTasks(projectId),
        _projectRepo.getNotifications(projectId),
      ]);
      if (!state.isRealJwt) return;
      final remoteMembers = results[0] as List<MemberModel>;
      final remoteTasks = results[1] as List<TaskModel>;
      final remoteLogs = results[2];

      final memberById = {for (final m in remoteMembers) m.id: m.name};
      final existingComments = {
        for (final t in state.allTasks) t.id: t.comments
      };
      final enrichedTasks = remoteTasks
          .map((t) => t.copyWith(
                assigneeName: t.assigneeId != null
                    ? (memberById[t.assigneeId] ?? 'Anggota')
                    : 'Unassigned',
                comments: existingComments[t.id] ?? t.comments,
              ))
          .toList();

      final otherTasks =
          state.allTasks.where((t) => t.projectId != projectId).toList();
      final otherMembers =
          state.allMembers.where((m) => m.projectId != projectId).toList();

      final mappedNotifs = remoteLogs
          .whereType<Map<String, dynamic>>()
          .map((log) => NotificationItem(
                id: (log['id'] as num?)?.toInt() ?? 0,
                title: (log['actor'] ?? 'Sistem').toString(),
                taskTitle: (log['action'] ?? '').toString(),
                recipientName: 'Tim',
                action: 'Aktivitas real-time',
                time: (log['created_at'] ?? '').toString().split('T').first,
                unread: true,
              ))
          .toList();

      state = state.copyWith(
        allTasks: [...otherTasks, ...enrichedTasks],
        allMembers: [...otherMembers, ...remoteMembers],
        notifications:
            mappedNotifs.isNotEmpty ? mappedNotifs : state.notifications,
      );
      await _persistCache();
    } catch (_) {}
  }

  Future<void> selectProject(int projectId) async {
    state = state.copyWith(activeProjectId: projectId);
    await _persistCache();
    await loadProjectData(projectId);
    await _startRealtime(projectId);
  }

  Future<void> createProject({
    required String name,
    String description = '',
    String? deadline,
    String theme = 'blue_campus',
  }) async {
    if (!state.isProjectLeader) return;
    final tempId = DateTime.now().millisecondsSinceEpoch;
    final newProj = ProjectModel(
      id: tempId,
      name: name,
      description: description,
      ownerId: state.user?.id ?? 0,
      deadline: deadline,
      theme: theme,
    );
    final leadMember = MemberModel(
      id: tempId + 1,
      projectId: tempId,
      userId: state.user?.id,
      name: state.user?.name ?? 'Project Leader',
      email: state.user?.email ?? 'leader@teamly.app',
      role: 'Project Manager',
      colorHex: '#F97316',
    );

    state = state.copyWith(
      projects: [newProj, ...state.projects],
      allMembers: [leadMember, ...state.allMembers],
      activeProjectId: tempId,
      simulatedRole: 'leader',
    );
    _addNotification(name, 'Project baru dibuat');
    await _persistCache();

    if (state.isRealJwt) {
      try {
        final created = await _projectRepo.createProject({
          'name': name,
          'description': description,
          'deadline':
              (deadline != null && deadline.isNotEmpty) ? deadline : null,
        });
        final createdWithOwner = created.copyWith(
          ownerId: created.ownerId != 0 ? created.ownerId : state.user?.id,
        );
        state = state.copyWith(
          projects: state.projects
              .map((p) => p.id == tempId ? createdWithOwner : p)
              .toList(),
          allMembers: state.allMembers
              .map((m) => m.projectId == tempId
                  ? m.copyWith(projectId: createdWithOwner.id)
                  : m)
              .toList(),
          activeProjectId: createdWithOwner.id,
        );
        await loadProjectData(createdWithOwner.id);
        await _persistCache();
      } catch (_) {}
    }
  }

  Future<void> deleteProject(int projectId) async {
    if (!state.isProjectLeader) return;
    final nextProjects =
        state.projects.where((p) => p.id != projectId).toList();
    final nextActive = state.activeProjectId == projectId
        ? (nextProjects.isNotEmpty ? nextProjects.first.id : null)
        : state.activeProjectId;

    state = state.copyWith(
      projects: nextProjects,
      allTasks: state.allTasks.where((t) => t.projectId != projectId).toList(),
      allMembers:
          state.allMembers.where((m) => m.projectId != projectId).toList(),
      activeProjectId: nextActive,
      clearActiveProject: nextActive == null,
    );
    await _persistCache();

    if (state.isRealJwt) {
      try {
        await _projectRepo.deleteProject(projectId);
      } catch (_) {}
    }
  }

  Future<void> applyIdeaAsProject(ProjectIdeaCardModel idea) async {
    if (!state.isProjectLeader) return;
    final tempId = DateTime.now().millisecondsSinceEpoch;
    final newProj = ProjectModel(
      id: tempId,
      name: idea.name,
      description: idea.description,
      ownerId: state.user?.id ?? 0,
      theme: idea.bannerTheme,
    );
    final leadMember = MemberModel(
      id: tempId + 1,
      projectId: tempId,
      userId: state.user?.id,
      name: state.user?.name ?? 'Project Leader',
      email: state.user?.email ?? 'leader@teamly.app',
      role: 'Project Manager',
      colorHex: '#F97316',
    );
    const slots = ['08.30', '10.30', '13.00', '15.30', '17.00'];
    final generatedTasks = <TaskModel>[];
    for (var i = 0; i < idea.tasks.length; i++) {
      final t = idea.tasks[i];
      generatedTasks.add(TaskModel(
        id: 'gt_${tempId}_$i',
        projectId: tempId,
        title: t.title,
        description: t.description,
        status: 'todo',
        priority: t.priority,
        estimatedHours: t.estimatedHours,
        assigneeName: 'Unassigned',
        category: t.role.isNotEmpty ? t.role : 'Task',
        timeSlot: slots[i % slots.length],
      ));
    }

    final defaultPrd = ProjectDocModel(
      id: 'doc_${tempId}_1',
      projectId: tempId,
      title: '${idea.name} — PRD & Fitur',
      url:
          'https://docs.google.com/document/d/1BxiMVs0XRA5nFMdKvBdBZjgmUUqptlbs74OgvE2upms/edit?usp=sharing',
      author: state.user?.name ?? 'nahda',
      updatedAt: 'Baru saja',
      type: 'google_doc',
    );

    state = state.copyWith(
      projects: [newProj, ...state.projects],
      allMembers: [leadMember, ...state.allMembers],
      allTasks: [...generatedTasks, ...state.allTasks],
      allDocs: [defaultPrd, ...state.allDocs],
      activeProjectId: tempId,
      simulatedRole: 'leader',
    );
    _addNotification(idea.name, 'Workspace dibuat dari rekomendasi AI');
    await _persistCache();

    if (state.isRealJwt) {
      try {
        final created = await _projectRepo.createProject({
          'name': idea.name,
          'description': idea.description,
          'deadline': null,
        });
        final createdWithOwner = created.copyWith(
          ownerId: created.ownerId != 0 ? created.ownerId : state.user?.id,
        );
        state = state.copyWith(
          projects: state.projects
              .map((p) => p.id == tempId ? createdWithOwner : p)
              .toList(),
          allMembers: state.allMembers
              .map((m) => m.projectId == tempId
                  ? m.copyWith(projectId: createdWithOwner.id)
                  : m)
              .toList(),
          allTasks: state.allTasks
              .map((task) => task.projectId == tempId
                  ? task.copyWith(projectId: createdWithOwner.id)
                  : task)
              .toList(),
          activeProjectId: createdWithOwner.id,
        );
        for (final t in idea.tasks) {
          await _taskRepo.createTask(createdWithOwner.id, {
            'title': t.title,
            'description': t.description,
            'status': 'todo',
            'priority': t.priority,
            'deadline': null,
            'estimated_hours': t.estimatedHours,
            'assignee_id': null,
          });
        }
        await loadProjectData(createdWithOwner.id);
        await _persistCache();
      } catch (_) {}
    }
  }

  Future<void> createTask({
    required String title,
    String description = '',
    String status = 'todo',
    String priority = 'medium',
    String? deadline,
    double estimatedHours = 4,
    int? assigneeId,
    String category = 'Frontend',
    String timeSlot = '10.00',
  }) async {
    final project = state.currentProject;
    if (project == null || !state.isProjectLeader) return;

    MemberModel? member;
    for (final m in state.currentMembers) {
      if (m.id == assigneeId) {
        member = m;
        break;
      }
    }

    final tempId = 't_${DateTime.now().millisecondsSinceEpoch}';
    final task = TaskModel(
      id: tempId,
      projectId: project.id,
      title: title,
      description: description,
      status: status,
      priority: priority,
      deadline: (deadline != null && deadline.isNotEmpty) ? deadline : null,
      estimatedHours: estimatedHours,
      assigneeId: assigneeId,
      assigneeName: member?.name ?? 'Unassigned',
      category: category,
      timeSlot: timeSlot,
    );

    state = state.copyWith(allTasks: [task, ...state.allTasks]);
    _addNotification(title, 'Tugas baru ditambahkan',
        recipient: task.assigneeName);
    await _persistCache();

    if (state.isRealJwt) {
      try {
        final created = await _taskRepo.createTask(project.id, {
          'title': title,
          'description': description,
          'status': status,
          'priority': priority,
          'deadline':
              (deadline != null && deadline.isNotEmpty) ? deadline : null,
          'estimated_hours': estimatedHours,
          'assignee_id': assigneeId,
        });
        final synced = created.copyWith(
          assigneeName: task.assigneeName,
          category: category,
          timeSlot: timeSlot,
        );
        state = state.copyWith(
          allTasks:
              state.allTasks.map((t) => t.id == tempId ? synced : t).toList(),
        );
        await _persistCache();
      } catch (_) {}
    }
  }

  Future<String?> updateTask(TaskModel updated) async {
    if (!state.isProjectLeader) {
      return 'Hanya Project Manager yang dapat mengubah tugas.';
    }
    final previous = state.allTasks;
    state = state.copyWith(
      allTasks:
          state.allTasks.map((t) => t.id == updated.id ? updated : t).toList(),
    );
    _addNotification(
      updated.title,
      'Tugas diperbarui (${statusLabel(updated.status)})',
      recipient: updated.assigneeName,
    );
    await _persistCache();

    if (state.isRealJwt) {
      try {
        final payload = state.isProjectLeader
            ? {
                'title': updated.title,
                'description': updated.description,
                'status': updated.status,
                'priority': updated.priority,
                'deadline':
                    (updated.deadline != null && updated.deadline!.isNotEmpty)
                        ? updated.deadline
                        : null,
                'estimated_hours': updated.estimatedHours,
                'assignee_id': updated.assigneeId,
              }
            : {'status': updated.status};
        final remote = await _taskRepo.updateTask(updated.id, payload);
        final synced = remote.copyWith(
          assigneeName: updated.assigneeName,
          category: updated.category,
          timeSlot: updated.timeSlot,
          comments: updated.comments,
        );
        state = state.copyWith(
          allTasks: state.allTasks
              .map((t) => t.id == updated.id ? synced : t)
              .toList(),
        );
        await _persistCache();
      } catch (e) {
        state = state.copyWith(allTasks: previous);
        return ApiClient.errorMessage(e, 'Gagal menyimpan perubahan tugas');
      }
    }
    return null;
  }

  Future<void> changeTaskStatus(TaskModel task, String newStatus) async {
    await updateTask(task.copyWith(status: newStatus));
  }

  Future<void> deleteTask(TaskModel task) async {
    if (!state.isProjectLeader) return;
    state = state.copyWith(
      allTasks: state.allTasks.where((t) => t.id != task.id).toList(),
    );
    _addNotification(task.title, 'Tugas dihapus dari sprint',
        recipient: task.assigneeName);
    await _persistCache();

    if (state.isRealJwt) {
      try {
        await _taskRepo.deleteTask(task.id);
      } catch (_) {}
    }
  }

  Future<String?> addComment(TaskModel task, String text) async {
    final trimmedText = text.trim();
    if (trimmedText.isEmpty) return null;
    final author = state.user?.name ??
        (task.assigneeName != 'Unassigned' ? task.assigneeName : 'Anggota Tim');
    final comment = TaskComment(
      id: 'cmt_${DateTime.now().millisecondsSinceEpoch}',
      author: author,
      role: state.currentUserMember?.role ?? state.user?.role ?? 'Anggota Tim',
      text: trimmedText,
      time: 'Baru saja',
    );
    final previous = state.allTasks;
    final updated = task.copyWith(comments: [...task.comments, comment]);
    state = state.copyWith(
      allTasks:
          state.allTasks.map((t) => t.id == task.id ? updated : t).toList(),
    );
    _addNotification(task.title, 'Feedback baru dari $author',
        recipient: task.assigneeName);
    await _persistCache();

    if (state.isRealJwt) {
      try {
        final savedComment = await _taskRepo.addComment(task.id, trimmedText);
        final currentTask =
            state.allTasks.firstWhere((item) => item.id == task.id);
        final savedTask = currentTask.copyWith(
          comments: currentTask.comments
              .map((item) => item.id == comment.id ? savedComment : item)
              .toList(),
        );
        state = state.copyWith(
          allTasks: state.allTasks
              .map((item) => item.id == task.id ? savedTask : item)
              .toList(),
        );
        await _persistCache();
      } catch (error) {
        state = state.copyWith(allTasks: previous);
        await _persistCache();
        return ApiClient.errorMessage(error, 'Gagal mengirim komentar');
      }
    }
    return null;
  }

  Future<void> loadTaskComments(TaskModel task) async {
    if (!state.isRealJwt) return;
    try {
      final remote = await _taskRepo.getComments(task.id);
      final updated = task.copyWith(comments: remote);
      state = state.copyWith(
        allTasks:
            state.allTasks.map((t) => t.id == task.id ? updated : t).toList(),
      );
    } catch (_) {}
  }

  Future<String?> addMember({
    required String name,
    required String email,
    required String colorHex,
    String role = 'Member',
  }) async {
    final project = state.currentProject;
    if (project == null) return 'Pilih project terlebih dahulu.';
    if (!state.isProjectLeader) {
      return 'Hanya Project Manager yang dapat menambahkan anggota.';
    }
    final tempId = DateTime.now().millisecondsSinceEpoch;
    final normalizedEmail = email.trim().toLowerCase();
    if (state.currentMembers.any(
      (member) => member.email.toLowerCase() == normalizedEmail,
    )) {
      return 'Email tersebut sudah terdaftar di project ini.';
    }
    final knownUserId = switch (normalizedEmail) {
      'nafaucha@gmail.com' => 1,
      'admin@teamly.com' => 2,
      _ => null,
    };
    final member = MemberModel(
      id: state.isDemoSession ? (knownUserId ?? tempId) : tempId,
      projectId: project.id,
      userId: knownUserId,
      name: name,
      email: normalizedEmail,
      role: role,
      colorHex: colorHex,
    );
    final previousMembers = state.allMembers;
    state = state.copyWith(allMembers: [...state.allMembers, member]);
    _addNotification(project.name, 'Anggota baru $name bergabung',
        recipient: name);
    await _persistCache();

    if (state.isRealJwt) {
      try {
        final created = await _teamRepo.addMember(project.id, {
          'name': name,
          'email': normalizedEmail,
          'role': role,
        });
        state = state.copyWith(
          allMembers: state.allMembers
              .map((m) => m.id == tempId
                  ? MemberModel(
                      id: created.id,
                      projectId: created.projectId,
                      userId: created.userId,
                      name: created.name,
                      email: created.email,
                      role: role,
                      colorHex: colorHex,
                    )
                  : m)
              .toList(),
        );
        await _persistCache();
      } catch (error) {
        state = state.copyWith(allMembers: previousMembers);
        await _persistCache();
        return ApiClient.errorMessage(error, 'Gagal menambahkan anggota');
      }
    }
    return null;
  }

  Future<void> addSubtask(String taskId, String title) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;
    final sub = SubTaskItem(
      id: 'sub_${DateTime.now().millisecondsSinceEpoch}',
      title: trimmed,
      isDone: false,
    );
    final task = state.allTasks.firstWhere((t) => t.id == taskId);
    final updated = task.copyWith(subtasks: [...task.subtasks, sub]);
    await updateTask(updated);
  }

  Future<void> toggleSubtask(String taskId, String subtaskId) async {
    final task = state.allTasks.firstWhere((t) => t.id == taskId);
    final updatedSubtasks = task.subtasks
        .map((s) => s.id == subtaskId ? s.copyWith(isDone: !s.isDone) : s)
        .toList();
    final updated = task.copyWith(subtasks: updatedSubtasks);
    await updateTask(updated);
  }

  Future<void> addProjectDoc({
    required int projectId,
    required String title,
    required String url,
    String type = 'google_doc',
  }) async {
    final doc = ProjectDocModel(
      id: 'doc_${DateTime.now().millisecondsSinceEpoch}',
      projectId: projectId,
      title: title.trim(),
      url: url.trim(),
      author: state.user?.name ?? 'nahda',
      updatedAt: 'Baru saja',
      type: type,
    );
    state = state.copyWith(allDocs: [doc, ...state.allDocs]);
    await _persistCache();
  }

  Future<void> deleteProjectDoc(String docId) async {
    state = state.copyWith(
      allDocs: state.allDocs.where((d) => d.id != docId).toList(),
    );
    await _persistCache();
  }

  Future<void> removeMember(MemberModel member) async {
    if (!state.isProjectLeader) return;
    state = state.copyWith(
      allMembers: state.allMembers.where((m) => m.id != member.id).toList(),
    );
    await _persistCache();

    if (state.isRealJwt) {
      try {
        await _teamRepo.removeMember(member.projectId, member.id);
      } catch (_) {}
    }
  }

  Future<void> sendAiMessage(String message) async {
    final trimmed = message.trim();
    if (trimmed.isEmpty) return;
    state = state.copyWith(
      chatMessages: [
        ...state.chatMessages,
        ChatMessage(text: trimmed, isUser: true)
      ],
    );

    final project = state.currentProject;
    String answer;
    String provider = 'rule-based-fallback';

    if (project != null && state.isRealJwt) {
      try {
        final res = await _aiRepo.chat(projectId: project.id, message: trimmed);
        answer = (res['answer'] ?? '').toString();
        provider = (res['provider'] ?? 'gemini').toString();
      } catch (_) {
        answer =
            _aiRepo.localChatFallback(trimmed, project, state.currentTasks);
      }
    } else {
      answer = _aiRepo.localChatFallback(trimmed, project, state.currentTasks);
    }

    state = state.copyWith(
      chatMessages: [
        ...state.chatMessages,
        ChatMessage(text: answer, isUser: false, provider: provider),
      ],
    );
  }

  void markAllNotificationsRead() {
    state = state.copyWith(
      notifications:
          state.notifications.map((n) => n.copyWith(unread: false)).toList(),
    );
    _persistCache();
  }

  void _addNotification(String taskTitle, String action,
      {String recipient = 'Anggota Tim'}) {
    final item = NotificationItem(
      id: DateTime.now().millisecondsSinceEpoch,
      title: 'Aktivitas Tugas',
      taskTitle: taskTitle,
      recipientName: recipient,
      action: action,
      time: 'Baru saja',
      unread: true,
    );
    state = state.copyWith(
      notifications: [item, ...state.notifications.take(19)],
    );
  }

  static String statusLabel(String status) {
    switch (status) {
      case 'todo':
        return 'Belum Mulai';
      case 'doing':
        return 'Dikerjakan';
      case 'review':
        return 'Review';
      case 'done':
        return 'Selesai';
      default:
        return status;
    }
  }

  static List<NotificationItem> _defaultNotifications() => const [
        NotificationItem(
          id: 1,
          title: 'Selamat Datang',
          taskTitle: 'Teamly',
          recipientName: 'Tim Kelompok',
          action: 'Mulai dengan Temukan Ide atau muat data demo.',
          time: 'Baru saja',
          unread: true,
        ),
      ];
}

final teamlyProvider = StateNotifierProvider<TeamlyNotifier, TeamlyState>(
  (ref) => TeamlyNotifier(ref),
);
