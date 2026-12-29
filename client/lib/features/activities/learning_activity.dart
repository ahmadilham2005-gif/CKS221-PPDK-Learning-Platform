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

const activities = [
  Exercise('literacy', 'Letter match', [
    ('Apple starts with…', ['A', 'B', 'C'], 'A'),
    ('Ball starts with…', ['C', 'B', 'A'], 'B'),
  ]),
  Exercise('numeracy', 'Count the stars', [
    ('★ ★', ['1', '2', '3'], '2'),
    ('★ ★ ★', ['3', '1', '2'], '3'),
  ]),
  Exercise('living', 'Wash your hands', [
    ('What comes first?', ['Dry', 'Wet hands', 'Rinse'], 'Wet hands'),
    ('After wetting hands?', ['Soap', 'Dry', 'Finish'], 'Soap'),
    ('After scrubbing?', ['Dry', 'Rinse', 'Soap'], 'Rinse'),
    ('After rinsing?', ['Dry', 'Soap', 'Scrub'], 'Dry'),
  ]),
];
