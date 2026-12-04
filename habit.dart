// Console demo: print is intended here.
// ignore_for_file: avoid_print

class Habit {
  String name;
  int streak;
  Habit(this.name, this.streak);
  void showInfo() => print('$name - streak: $streak days');
}

void main() {
  List<Habit> habits = [Habit('Drink Water', 5), Habit('Read Book', 3)];
  Map<String, int> goals = {'Drink Water': 8, 'Read Book': 20};
  String? note;

  for (var h in habits) {
    h.showInfo();
  }
  print('Goal for Read Book: ${goals['Read Book']} pages');
  print('Note: ${note ?? "No note added"}');
}
