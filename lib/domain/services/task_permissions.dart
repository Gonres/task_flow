import '../models/task.dart';
import '../models/user.dart';

/// Whether [user] may change [task]: admins always, other members when they
/// created it or are assigned to it. Mirrors the database's `can_edit_task`,
/// so that screens only offer changes the server will accept. [user] must
/// carry the role from the member list, because sign-in doesn't know it.
bool canEditTask(Task task, User user) {
  return user.isAdmin ||
      task.createdById == user.id ||
      task.assigneeIds.contains(user.id);
}

/// Whether [user] may delete [task]: admins and the task's creator only, so
/// that an assignee can't remove work someone else planned.
bool canDeleteTask(Task task, User user) {
  return user.isAdmin || task.createdById == user.id;
}
