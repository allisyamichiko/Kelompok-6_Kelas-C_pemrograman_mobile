class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.role = 'member',
  });

  final int id;
  final String name;
  final String email;
  final String role;

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: (json['name'] ?? '').toString(),
        email: (json['email'] ?? '').toString(),
        role: (json['role'] ?? 'member').toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'role': role,
      };
}

class ProjectModel {
  const ProjectModel({
    required this.id,
    required this.name,
    this.description = '',
    this.ownerId = 0,
    this.startDate,
    this.deadline,
    this.theme = 'blue_campus',
    this.spaceKey = 'KAN',
  });

  final int id;
  final String name;
  final String description;
  final int ownerId;
  final String? startDate;
  final String? deadline;
  final String theme;
  final String spaceKey;

  factory ProjectModel.fromJson(Map<String, dynamic> json) => ProjectModel(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: (json['name'] ?? '').toString(),
        description: (json['description'] ?? '').toString(),
        ownerId: (json['owner_id'] as num?)?.toInt() ?? 0,
        startDate: json['start_date']?.toString(),
        deadline: json['deadline']?.toString(),
        theme: (json['theme'] ?? 'blue_campus').toString(),
        spaceKey: (json['space_key'] ?? 'KAN').toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'owner_id': ownerId,
        'start_date': startDate,
        'deadline': deadline,
        'theme': theme,
        'space_key': spaceKey,
      };

  ProjectModel copyWith({int? id, int? ownerId, String? name, String? spaceKey}) => ProjectModel(
        id: id ?? this.id,
        name: name ?? this.name,
        description: description,
        ownerId: ownerId ?? this.ownerId,
        startDate: startDate,
        deadline: deadline,
        theme: theme,
        spaceKey: spaceKey ?? this.spaceKey,
      );
}

class MemberModel {
  const MemberModel({
    required this.id,
    required this.projectId,
    this.userId,
    required this.name,
    required this.email,
    this.role = 'Member',
    this.colorHex = '#6366F1',
  });

  final int id;
  final int projectId;
  final int? userId;
  final String name;
  final String email;
  final String role;
  final String colorHex;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'TM';
    if (parts.length == 1) return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  factory MemberModel.fromJson(Map<String, dynamic> json) => MemberModel(
        id: (json['id'] as num?)?.toInt() ?? 0,
        projectId: (json['project_id'] as num?)?.toInt() ?? 0,
        userId: (json['user_id'] as num?)?.toInt(),
        name: (json['name'] ?? '').toString(),
        email: (json['email'] ?? '').toString(),
        role: (json['role'] ?? 'Member').toString(),
        colorHex: (json['bg'] ?? json['color_hex'] ?? '#6366F1').toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'project_id': projectId,
        'user_id': userId,
        'name': name,
        'email': email,
        'role': role,
        'bg': colorHex,
      };

  MemberModel copyWith({int? projectId, String? role}) => MemberModel(
        id: id,
        projectId: projectId ?? this.projectId,
        userId: userId,
        name: name,
        email: email,
        role: role ?? this.role,
        colorHex: colorHex,
      );
}

class SubTaskItem {
  const SubTaskItem({
    required this.id,
    required this.title,
    this.isDone = false,
  });

  final String id;
  final String title;
  final bool isDone;

  factory SubTaskItem.fromJson(Map<String, dynamic> json) => SubTaskItem(
        id: (json['id'] ?? '').toString(),
        title: (json['title'] ?? '').toString(),
        isDone: json['is_done'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'is_done': isDone,
      };

  SubTaskItem copyWith({String? title, bool? isDone}) => SubTaskItem(
        id: id,
        title: title ?? this.title,
        isDone: isDone ?? this.isDone,
      );
}

class ProjectDocModel {
  const ProjectDocModel({
    required this.id,
    required this.projectId,
    required this.title,
    required this.url,
    this.author = 'nahda',
    this.updatedAt = 'Baru saja',
    this.type = 'google_doc',
  });

  final String id;
  final int projectId;
  final String title;
  final String url;
  final String author;
  final String updatedAt;
  final String type;

  factory ProjectDocModel.fromJson(Map<String, dynamic> json) => ProjectDocModel(
        id: (json['id'] ?? '').toString(),
        projectId: (json['project_id'] as num?)?.toInt() ?? 0,
        title: (json['title'] ?? '').toString(),
        url: (json['url'] ?? '').toString(),
        author: (json['author'] ?? 'nahda').toString(),
        updatedAt: (json['updated_at'] ?? 'Baru saja').toString(),
        type: (json['type'] ?? 'google_doc').toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'project_id': projectId,
        'title': title,
        'url': url,
        'author': author,
        'updated_at': updatedAt,
        'type': type,
      };
}

class TaskComment {
  const TaskComment({
    required this.id,
    required this.author,
    required this.role,
    required this.text,
    required this.time,
  });

  final String id;
  final String author;
  final String role;
  final String text;
  final String time;

  factory TaskComment.fromJson(Map<String, dynamic> json) => TaskComment(
        id: (json['id'] ?? '').toString(),
        author: (json['author'] ?? '').toString(),
        role: (json['role'] ?? 'Anggota').toString(),
        text: (json['text'] ?? '').toString(),
        time: (json['time'] ?? 'Baru saja').toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'author': author,
        'role': role,
        'text': text,
        'time': time,
      };
}

class TaskModel {
  const TaskModel({
    required this.id,
    required this.projectId,
    required this.title,
    this.key,
    this.description = '',
    this.assigneeId,
    this.assigneeName = 'Unassigned',
    this.status = 'todo',
    this.priority = 'medium',
    this.deadline,
    this.startDate,
    this.estimatedHours = 4,
    this.category = 'Task',
    this.timeSlot = '10.00',
    this.comments = const [],
    this.subtasks = const [],
    this.labels = const [],
    this.parent,
    this.reporter = 'nahda',
    this.linkedDocs = const [],
  });

  final String id;
  final int projectId;
  final String title;
  final String? key;
  final String description;
  final int? assigneeId;
  final String assigneeName;
  final String status;
  final String priority;
  final String? deadline;
  final String? startDate;
  final double estimatedHours;
  final String category;
  final String timeSlot;
  final List<TaskComment> comments;
  final List<SubTaskItem> subtasks;
  final List<String> labels;
  final String? parent;
  final String reporter;
  final List<ProjectDocModel> linkedDocs;

  String get issueKey {
    if (key != null && key!.isNotEmpty) return key!;
    final numPart = id.replaceAll(RegExp(r'[^0-9]'), '');
    final safeNum = numPart.isNotEmpty
        ? (int.tryParse(numPart) != null ? (int.parse(numPart) % 100).toString() : '1')
        : '1';
    return 'KAN-$safeNum';
  }

  factory TaskModel.fromJson(Map<String, dynamic> json) => TaskModel(
        id: (json['id'] ?? '').toString(),
        projectId: (json['project_id'] as num?)?.toInt() ?? 0,
        title: (json['title'] ?? '').toString(),
        key: json['key']?.toString(),
        description: (json['description'] ?? '').toString(),
        assigneeId: (json['assignee_id'] as num?)?.toInt(),
        assigneeName: (json['assignee'] ?? 'Unassigned').toString(),
        status: (json['status'] ?? 'todo').toString(),
        priority: (json['priority'] ?? 'medium').toString(),
        deadline: json['deadline']?.toString(),
        startDate: json['start_date']?.toString(),
        estimatedHours: (json['estimated_hours'] as num?)?.toDouble() ?? 4.0,
        category: (json['category'] ?? 'Task').toString(),
        timeSlot: (json['time_slot'] ?? '10.00').toString(),
        comments: (json['comments'] as List?)
                ?.whereType<Map<String, dynamic>>()
                .map(TaskComment.fromJson)
                .toList() ??
            const [],
        subtasks: (json['subtasks'] as List?)
                ?.whereType<Map<String, dynamic>>()
                .map(SubTaskItem.fromJson)
                .toList() ??
            const [],
        labels: (json['labels'] as List?)?.map((e) => e.toString()).toList() ?? const [],
        parent: json['parent']?.toString(),
        reporter: (json['reporter'] ?? 'nahda').toString(),
        linkedDocs: (json['linked_docs'] as List?)
                ?.whereType<Map<String, dynamic>>()
                .map(ProjectDocModel.fromJson)
                .toList() ??
            const [],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'project_id': projectId,
        'title': title,
        'key': key,
        'description': description,
        'assignee_id': assigneeId,
        'assignee': assigneeName,
        'status': status,
        'priority': priority,
        'deadline': deadline,
        'start_date': startDate,
        'estimated_hours': estimatedHours,
        'category': category,
        'time_slot': timeSlot,
        'comments': comments.map((c) => c.toJson()).toList(),
        'subtasks': subtasks.map((s) => s.toJson()).toList(),
        'labels': labels,
        'parent': parent,
        'reporter': reporter,
        'linked_docs': linkedDocs.map((d) => d.toJson()).toList(),
      };

  TaskModel copyWith({
    String? id,
    int? projectId,
    String? title,
    String? key,
    String? description,
    int? assigneeId,
    bool clearAssignee = false,
    String? assigneeName,
    String? status,
    String? priority,
    String? deadline,
    bool clearDeadline = false,
    String? startDate,
    double? estimatedHours,
    String? category,
    String? timeSlot,
    List<TaskComment>? comments,
    List<SubTaskItem>? subtasks,
    List<String>? labels,
    String? parent,
    String? reporter,
    List<ProjectDocModel>? linkedDocs,
  }) =>
      TaskModel(
        id: id ?? this.id,
        projectId: projectId ?? this.projectId,
        title: title ?? this.title,
        key: key ?? this.key,
        description: description ?? this.description,
        assigneeId: clearAssignee ? null : (assigneeId ?? this.assigneeId),
        assigneeName: assigneeName ?? this.assigneeName,
        status: status ?? this.status,
        priority: priority ?? this.priority,
        deadline: clearDeadline ? null : (deadline ?? this.deadline),
        startDate: startDate ?? this.startDate,
        estimatedHours: estimatedHours ?? this.estimatedHours,
        category: category ?? this.category,
        timeSlot: timeSlot ?? this.timeSlot,
        comments: comments ?? this.comments,
        subtasks: subtasks ?? this.subtasks,
        labels: labels ?? this.labels,
        parent: parent ?? this.parent,
        reporter: reporter ?? this.reporter,
        linkedDocs: linkedDocs ?? this.linkedDocs,
      );
}

class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.title,
    required this.taskTitle,
    required this.recipientName,
    required this.action,
    required this.time,
    this.unread = false,
  });

  final int id;
  final String title;
  final String taskTitle;
  final String recipientName;
  final String action;
  final String time;
  final bool unread;

  factory NotificationItem.fromJson(Map<String, dynamic> json) => NotificationItem(
        id: (json['id'] as num?)?.toInt() ?? 0,
        title: (json['title'] ?? '').toString(),
        taskTitle: (json['task_title'] ?? json['taskTitle'] ?? '').toString(),
        recipientName: (json['recipient_name'] ?? json['recipientName'] ?? '').toString(),
        action: (json['action'] ?? '').toString(),
        time: (json['time'] ?? 'Baru saja').toString(),
        unread: json['unread'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'task_title': taskTitle,
        'recipient_name': recipientName,
        'action': action,
        'time': time,
        'unread': unread,
      };

  NotificationItem copyWith({bool? unread}) => NotificationItem(
        id: id,
        title: title,
        taskTitle: taskTitle,
        recipientName: recipientName,
        action: action,
        time: time,
        unread: unread ?? this.unread,
      );
}

class GeneratedTaskIdea {
  const GeneratedTaskIdea({
    required this.title,
    this.description = '',
    this.priority = 'medium',
    this.estimatedHours = 4,
    this.role = 'Developer',
  });

  final String title;
  final String description;
  final String priority;
  final double estimatedHours;
  final String role;

  factory GeneratedTaskIdea.fromJson(Map<String, dynamic> json) => GeneratedTaskIdea(
        title: (json['title'] ?? '').toString(),
        description: (json['description'] ?? '').toString(),
        role: (json['role'] ?? 'Developer').toString(),
        estimatedHours: (json['estimated_hours'] as num?)?.toDouble() ?? 4.0,
        priority: (json['priority'] ?? 'medium').toString(),
      );

  Map<String, dynamic> toJson() => {
        'title': title,
        'description': description,
        'role': role,
        'estimated_hours': estimatedHours,
        'priority': priority,
      };
}

class ProjectIdeaCardModel {
  const ProjectIdeaCardModel({
    required this.id,
    required this.name,
    this.tagline = '',
    required this.description,
    this.category = 'Umum',
    this.difficulty = 'Standar',
    this.targetPlatform = 'Mobile App',
    this.problemStatement = '',
    this.targetAudience = '',
    this.keyFeatures = const [],
    this.techStack = const [],
    this.features = const [],
    this.tasks = const [],
    this.roles = const [],
    this.bannerTheme = 'blue_campus',
    this.matchPercentage = 95,
  });

  final String id;
  final String name;
  final String tagline;
  final String description;
  final String category;
  final String difficulty;
  final String targetPlatform;
  final String problemStatement;
  final String targetAudience;
  final List<String> keyFeatures;
  final List<String> techStack;
  final List<String> features;
  final List<GeneratedTaskIdea> tasks;
  final List<String> roles;
  final String bannerTheme;
  final int matchPercentage;

  factory ProjectIdeaCardModel.fromJson(Map<String, dynamic> json) => ProjectIdeaCardModel(
        id: (json['id'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        tagline: (json['tagline'] ?? '').toString(),
        description: (json['description'] ?? '').toString(),
        category: (json['category'] ?? '').toString(),
        difficulty: (json['difficulty'] ?? 'Standar').toString(),
        targetPlatform: (json['target_platform'] ?? 'Mobile App').toString(),
        problemStatement: (json['problem_statement'] ?? '').toString(),
        targetAudience: (json['target_audience'] ?? '').toString(),
        keyFeatures: (json['key_features'] as List?)?.map((e) => e.toString()).toList() ?? const [],
        techStack: (json['tech_stack'] as List?)?.map((e) => e.toString()).toList() ?? const [],
        features: (json['features'] as List?)?.map((e) => e.toString()).toList() ?? const [],
        tasks: (json['tasks'] as List?)
                ?.whereType<Map<String, dynamic>>()
                .map(GeneratedTaskIdea.fromJson)
                .toList() ??
            const [],
        roles: (json['roles'] as List?)?.map((e) => e.toString()).toList() ?? const [],
        bannerTheme: (json['banner_theme'] ?? 'blue_campus').toString(),
        matchPercentage: (json['match_percentage'] as num?)?.toInt() ?? 95,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'tagline': tagline,
        'description': description,
        'category': category,
        'difficulty': difficulty,
        'target_platform': targetPlatform,
        'problem_statement': problemStatement,
        'target_audience': targetAudience,
        'key_features': keyFeatures,
        'tech_stack': techStack,
        'features': features,
        'tasks': tasks.map((t) => t.toJson()).toList(),
        'roles': roles,
        'banner_theme': bannerTheme,
        'match_percentage': matchPercentage,
      };
}
