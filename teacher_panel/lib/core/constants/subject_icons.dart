/// Maps a free-form subject name (FR / EN / AR fragments) to a single glyph
/// rendered inside the colored circle of [GroupIcon].
///
/// Falls back to a generic "📚" book icon when the subject is unknown.
abstract final class SubjectIcons {
  static String glyphFor(String? subject) {
    final s = (subject ?? '').toLowerCase().trim();
    if (s.isEmpty) return '📚';
    if (s.contains('math')) return 'Σ';
    if (s.contains('phys')) return '⚛';
    if (s.contains('chim') || s.contains('chem')) return '⚗';
    if (s.contains('svt') || s.contains('bio') || s.contains('life') || s.contains('nature')) {
      return '🧬';
    }
    if (s.contains('hist') || s.contains('géo') || s.contains('geo')) return '🏛';
    if (s.contains('fran') || s.contains('french')) return 'A';
    if (s.contains('angl') || s.contains('engl')) return 'E';
    if (s.contains('arab') || s.contains('عرب')) return 'ع';
    if (s.contains('philo')) return '∞';
    if (s.contains('info') || s.contains('comput')) return '⌘';
    if (s.contains('eco') || s.contains('econ')) return '€';
    if (s.contains('sport') || s.contains('eps')) return '⚽';
    if (s.contains('art') || s.contains('music')) return '🎨';
    return '📚';
  }
}
