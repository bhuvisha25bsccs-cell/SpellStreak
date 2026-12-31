enum ScrambleLevel { beginner, intermediate, advanced }

extension ScrambleLevelLabel on ScrambleLevel {
  String get label => switch (this) {
    ScrambleLevel.beginner => 'Beginner',
    ScrambleLevel.intermediate => 'Intermediate',
    ScrambleLevel.advanced => 'Advanced',
  };

  int get points => switch (this) {
    ScrambleLevel.beginner => 1,
    ScrambleLevel.intermediate => 2,
    ScrambleLevel.advanced => 3,
  };

  int get shufflePasses => switch (this) {
    ScrambleLevel.beginner => 1,
    ScrambleLevel.intermediate => 3,
    ScrambleLevel.advanced => 6,
  };
}
