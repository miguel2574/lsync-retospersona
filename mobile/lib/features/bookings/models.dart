import '../lessons/models.dart';

enum BookingStatus { booked, done }

/// Hueco libre de un profesor.
class Slot {
  const Slot({required this.instructor, required this.start, required this.end});

  final String instructor;
  final DateTime start;
  final DateTime end;
}

/// Clase reservada (próxima) o realizada (historial, con su resumen).
class Booking {
  const Booking({
    required this.id,
    required this.student,
    required this.instructor,
    required this.start,
    required this.end,
    required this.status,
    this.km = 0,
    this.faults = 0,
    this.comments = 0,
    this.result,
  });

  final String id;
  final String student;
  final String instructor;
  final DateTime start;
  final DateTime end;
  final BookingStatus status;
  final double km;
  final int faults;
  final int comments;

  /// Resumen completo de la clase, si se dio en la app (las de la demo lo generan aparte).
  final LessonResult? result;
}
