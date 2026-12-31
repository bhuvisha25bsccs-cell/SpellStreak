enum MissingLetterLevel { beginner, intermediate, advanced }

extension MissingLetterLevelLabel on MissingLetterLevel {
  String get label => switch (this) {
    MissingLetterLevel.beginner => 'Beginner',
    MissingLetterLevel.intermediate => 'Intermediate',
    MissingLetterLevel.advanced => 'Advanced',
  };

  int get missingCount => switch (this) {
    MissingLetterLevel.beginner => 1,
    MissingLetterLevel.intermediate => 2,
    MissingLetterLevel.advanced => 3,
  };
}
