enum EventKind { fault, comment }

/// Temas con los que el profesor puede etiquetar una falta o un comentario con un toque.
const lessonTopics = [
  'Retrovisores',
  'Rotondas',
  'Frenado',
  'Velocidad',
  'Intermitentes',
  'Señales',
  'Incorporación',
];

/// Falta o comentario anotado por el profesor durante la clase.
class LessonEvent {
  const LessonEvent({required this.kind, required this.at, this.topic, this.note});

  final EventKind kind;

  /// Tiempo de clase en el que se anotó.
  final Duration at;

  /// Tema elegido con un toque ("Rotondas"), si lo hay.
  final String? topic;

  /// Explicación del profesor (en la app real, dictada por voz).
  final String? note;

  String get label => kind == EventKind.fault ? 'Falta' : 'Comentario';

  LessonEvent withTopic(String? topic) => LessonEvent(kind: kind, at: at, topic: topic, note: note);
}

/// Resumen de una clase terminada.
class LessonResult {
  const LessonResult({
    required this.duration,
    required this.km,
    required this.events,
    this.harshBrakes = 0,
  });

  final Duration duration;
  final double km;
  final List<LessonEvent> events;

  /// Frenazos o acelerones bruscos detectados por el móvil.
  final int harshBrakes;

  int get faults => events.where((e) => e.kind == EventKind.fault).length;
  int get comments => events.where((e) => e.kind == EventKind.comment).length;

  double get averageSpeed => duration.inSeconds == 0 ? 0 : km / (duration.inSeconds / 3600);
}

/// "12:34"
String formatElapsed(Duration d) {
  final m = d.inMinutes.toString().padLeft(2, '0');
  final s = (d.inSeconds % 60).toString().padLeft(2, '0');
  return '$m:$s';
}
