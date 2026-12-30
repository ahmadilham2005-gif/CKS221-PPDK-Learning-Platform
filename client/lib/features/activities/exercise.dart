abstract interface class LearningActivity {
  String get id;
  String get title;
  List<(String, List<String>, String)> get rounds;
}

class Exercise implements LearningActivity {
  @override
  final String id;
  @override
  final String title;
  @override
  final List<(String, List<String>, String)> rounds;
  const Exercise(this.id, this.title, this.rounds);
}
