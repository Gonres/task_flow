import 'package:supabase_flutter/supabase_flutter.dart';

import '../../dto/comment_dto.dart';
import '../../repositories/translate_supabase_errors.dart';
import 'comment_dao.dart';

/// Accesses the `comments` table.
class SupabaseCommentDao implements CommentDao {
  new({required this._client});

  static const String _table = 'comments';

  final SupabaseClient _client;

  @override
  Stream<List<CommentDto>> streamByTaskId(String taskId) {
    return translateSupabaseStreamErrors(
      _client
          .from(_table)
          .stream(primaryKey: <String>['id'])
          .eq('task_id', taskId)
          .order('created_at', ascending: true)
          .map(_toDtos),
    );
  }

  /// Inserts the comment; the database fills in the author from the
  /// signed-in user, so nobody can comment in someone else's name.
  @override
  Future<void> insert({required String taskId, required String text}) async {
    await translateSupabaseErrors(() {
      return _client.from(_table).insert(<String, Object>{
        'task_id': taskId,
        'text': text,
      });
    });
  }

  static List<CommentDto> _toDtos(List<Map<String, dynamic>> rows) {
    return rows.map(_toDto).toList();
  }

  /// Parses a comment row; `created_at` arrives in UTC and is shown in local
  /// time.
  static CommentDto _toDto(Map<String, dynamic> row) {
    return CommentDto(
      id: row['id'] as String,
      taskId: row['task_id'] as String,
      authorId: row['author_id'] as String,
      text: row['text'] as String,
      createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
    );
  }
}
