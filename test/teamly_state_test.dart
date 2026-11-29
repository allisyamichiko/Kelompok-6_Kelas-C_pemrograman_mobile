import 'package:flutter_test/flutter_test.dart';
import 'package:teamly_flutter/core/state/teamly_provider.dart';
import 'package:teamly_flutter/shared/models/teamly_models.dart';

void main() {
  group('TeamlyState.isProjectLeader', () {
    const project = ProjectModel(id: 7, name: 'Project', ownerId: 0);
    const user = UserModel(id: 12, name: 'Ayu', email: 'ayu@example.com');

    test('recognizes the creator by leader membership when owner id is missing', () {
      final state = TeamlyState(
        user: user,
        projects: const [project],
        activeProjectId: project.id,
        simulatedRole: 'member',
        allMembers: const [
          MemberModel(
            id: 1,
            projectId: 7,
            userId: 12,
            name: 'Ayu',
            email: 'ayu@example.com',
            role: 'Project Leader',
          ),
        ],
      );

      expect(state.isProjectLeader, isTrue);
    });

    test('keeps a project member from becoming leader through demo fallback', () {
      final state = TeamlyState(
        user: user,
        projects: const [project],
        activeProjectId: project.id,
        simulatedRole: 'leader',
        allMembers: const [
          MemberModel(
            id: 2,
            projectId: 7,
            userId: 12,
            name: 'Ayu',
            email: 'ayu@example.com',
            role: 'Member',
          ),
        ],
      );

      expect(state.isProjectLeader, isFalse);
    });

    test('uses project owner id as the source of truth', () {
      const state = TeamlyState(
        user: user,
        projects: [ProjectModel(id: 7, name: 'Project', ownerId: 99)],
        activeProjectId: 7,
        allMembers: [],
      );

      expect(state.isProjectLeader, isFalse);
    });
  });
}
