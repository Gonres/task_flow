import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:task_flow/data/repositories/repository_exception.dart';
import 'package:task_flow/data/repositories/translate_supabase_errors.dart';

void main() {
  test('ignores a slow live-update connection but keeps the data', () async {
    final Stream<List<String>> source =
        Stream<List<String>>.fromIterable(<List<String>>[
          <String>['To Do'],
        ]).asyncExpand((List<String> first) async* {
          yield first;
          throw const RealtimeSubscribeException(
            RealtimeSubscribeStatus.timedOut,
          );
        });

    final List<List<String>> events = await translateSupabaseStreamErrors(
      source,
    ).toList();

    expect(events, <List<String>>[
      <String>['To Do'],
    ]);
  });

  test('reports a missing table as a message the screen can show', () async {
    final Stream<int> source = Stream<int>.error(
      const PostgrestException(message: 'missing', code: '42P01'),
    );

    await expectLater(
      translateSupabaseStreamErrors(source),
      emitsError(
        isA<RepositoryException>().having(
          (RepositoryException e) => e.message,
          'message',
          contains('isn’t set up yet'),
        ),
      ),
    );
  });
}
