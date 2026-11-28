import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock.dart';
import '../../core/dates.dart';
import '../../demo/demo_data.dart';
import '../lessons/models.dart';
import 'models.dart';

/// Todas las clases de la autoescuela (en memoria: las reservas viven mientras la app esté abierta).
final bookingsProvider = NotifierProvider<BookingsController, List<Booking>>(
  BookingsController.new,
);

class BookingsController extends Notifier<List<Booking>> {
  @override
  List<Booking> build() => demoBookings(ref.read(nowProvider));

  /// Reserva un hueco para el alumno.
  void book(Slot slot, String student) {
    state = [
      ...state,
      Booking(
        id: 'b${state.length + 1}',
        student: student,
        instructor: slot.instructor,
        start: slot.start,
        end: slot.end,
        status: BookingStatus.booked,
      ),
    ];
  }

  /// Marca una clase como realizada con el resumen de lo que pasó en ella.
  void complete(String id, LessonResult result) {
    state = [
      for (final b in state)
        if (b.id == id)
          Booking(
            id: b.id,
            student: b.student,
            instructor: b.instructor,
            start: b.start,
            end: b.end,
            status: BookingStatus.done,
            km: result.km,
            faults: result.faults,
            comments: result.comments,
            result: result,
          )
        else
          b,
    ];
  }
}

/// Clases del usuario (como alumno o como profesor), de la más próxima a la más lejana.
List<Booking> bookingsOf(List<Booking> all, {required String name, required bool instructor}) {
  final mine = all.where((b) => instructor ? b.instructor == name : b.student == name).toList();
  mine.sort((a, b) => a.start.compareTo(b.start));
  return mine;
}

/// Huecos libres de un día: de lunes a viernes, desde mañana, sin los ya reservados.
List<Slot> slotsOn(DateTime day, List<Booking> all, DateTime now) {
  final today = dateOnly(now);
  if (!day.isAfter(today) || day.weekday > DateTime.friday) return const [];
  return [
    for (final hour in slotHours)
      if (!all.any((b) => b.start == DateTime(day.year, day.month, day.day, hour)))
        Slot(
          instructor: demoInstructor.name,
          start: DateTime(day.year, day.month, day.day, hour),
          end: DateTime(
            day.year,
            day.month,
            day.day,
            hour,
          ).add(const Duration(minutes: lessonMinutes)),
        ),
  ];
}

/// Clases que le quedan al alumno en su bono: las compradas menos las reservadas y hechas.
int classesLeft(List<Booking> all, String student) =>
    demoBonoClasses - all.where((b) => b.student == student).length;
