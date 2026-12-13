/// How much of a set of tasks is finished, such as 14 of 18.
class const Progress({this.done = 0, this.total = 0}) {
  final int done;
  final int total;

  /// Share of finished tasks from 0 to 1, or 0 when there are none.
  double get fraction => total == 0 ? 0 : done / total;
}
