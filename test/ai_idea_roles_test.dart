import 'package:flutter_test/flutter_test.dart';
import 'package:teamly_flutter/core/network/api_client.dart';
import 'package:teamly_flutter/features/ai_assistant/repositories/ai_repository.dart';

void main() {
  test('local idea generator returns role specialties for teams over five', () {
    final ideas = AiRepository(ApiClient()).localGenerateIdeas(
      domain: 'kampus',
      memberCount: 7,
      platform: 'Mobile',
    );

    expect(ideas, isNotEmpty);
    expect(ideas.first.roles, [
      'Project Manager',
      'UI/UX Designer',
      'Frontend Developer',
      'Backend Developer',
      'QA Engineer',
      'Database Engineer',
      'DevOps Engineer',
    ]);
    expect(
      ideas.first.tasks.every((task) => ideas.first.roles.contains(task.role)),
      isTrue,
    );
  });
}
