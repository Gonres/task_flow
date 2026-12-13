/// How much unfinished work a member has in a period: the number of tasks
/// and their estimated minutes together.
class const Workload({this.taskCount = 0, this.minutes = 0}) {
  final int taskCount;
  final int minutes;
}
