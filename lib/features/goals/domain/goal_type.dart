/// Was der Nutzer mit seinem Körpergewicht erreichen möchte.
enum GoalType {
  lose('Abnehmen'),
  maintain('Halten'),
  gain('Zunehmen');

  const GoalType(this.label);

  final String label;
}
