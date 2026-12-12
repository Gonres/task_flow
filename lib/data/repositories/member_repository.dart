import '../../domain/models/user.dart';

/// Contract for reading the team's members, for example to assign them to
/// tasks or show who wrote a comment.
abstract class MemberRepository {
  /// Emits all team members sorted by name, and again whenever someone joins
  /// or changes their name.
  Stream<List<User>> streamMembers();
}
