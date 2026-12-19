import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/data/dao/member/member_dao.dart';
import 'package:task_flow/data/dto/member_dto.dart';
import 'package:task_flow/data/repositories/member/member_repository.dart';
import 'package:task_flow/domain/models/user.dart';
import 'package:task_flow/domain/models/user_role.dart';

void main() {
  test('turns rows into users and changes them through the DAO', () async {
    final _MemoryMemberDao dao = _MemoryMemberDao();
    final MemberRepository repository = MemberRepository(dao: dao);

    await repository.updateRole(userId: '1', role: UserRole.admin);
    await repository.updateMemberActive(userId: '1', isActive: false);

    final User user = (await repository.streamMembers().first).single;
    expect(user.name, 'Aisha Khan');
    expect(user.role, UserRole.admin);
    expect(user.isActive, isFalse);
  });
}

/// Keeps rows in a list, so that the repository is tested without Supabase.
class _MemoryMemberDao implements MemberDao {
  MemberDto _row = const MemberDto(
    id: '1',
    email: 'aisha@taskflow.app',
    fullName: 'Aisha Khan',
    role: 'member',
    isActive: true,
  );

  @override
  Stream<List<MemberDto>> streamAll() {
    return Stream<List<MemberDto>>.value(<MemberDto>[_row]);
  }

  @override
  Future<void> updateRole(String id, String role) async {
    _row = _copy(role: role, isActive: _row.isActive);
  }

  @override
  Future<void> updateActive(String id, {required bool isActive}) async {
    _row = _copy(role: _row.role, isActive: isActive);
  }

  MemberDto _copy({required String role, required bool isActive}) {
    return MemberDto(
      id: _row.id,
      email: _row.email,
      fullName: _row.fullName,
      role: role,
      isActive: isActive,
    );
  }
}
