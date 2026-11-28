import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock.dart';
import '../../core/dates.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../demo/demo_data.dart';
import '../accessibility/accessibility_screen.dart';
import '../auth/session.dart';
import '../bookings/book_class_screen.dart';
import '../bookings/bookings_provider.dart';
import '../bookings/history_screen.dart';
import '../bookings/instructor_agenda_screen.dart';
import '../bookings/models.dart';
import '../lessons/pre_lesson_screen.dart';
import '../notifications/notices_screen.dart';
import '../progress/progress_screen.dart';

/// Pantallas 3 y 8: inicio del alumno y del profesor, con tarjetas grandes y barra inferior.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  void _open(BuildContext context, Widget screen) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider).user!;
    final now = ref.watch(nowProvider);
    final all = ref.watch(bookingsProvider);
    final mine = bookingsOf(all, name: user.name, instructor: user.isInstructor);
    final next = mine
        .where((b) => b.status == BookingStatus.booked && b.end.isAfter(now))
        .firstOrNull;
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;
    final tokens = LsTokens.of(context);
    final unread = (user.isInstructor ? demoInstructorNotices : demoNotices)
        .where((n) => n.unread)
        .length;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
                children: [
                  Text(demoSchoolName, style: text.bodyMedium?.copyWith(color: muted)),
                  const SizedBox(height: 2),
                  Semantics(
                    header: true,
                    child: Text('Hola, ${user.name}', style: text.headlineMedium),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user.isInstructor ? 'Profesor' : 'Alumno',
                    style: text.bodyMedium?.copyWith(color: muted),
                  ),
                  if (!user.isInstructor) ...[
                    const SizedBox(height: 6),
                    ScreenHint(
                      icon: Icons.confirmation_number_outlined,
                      text:
                          'Te quedan ${plural(classesLeft(all, user.name), 'clase', 'clases')} '
                          'en tu bono',
                    ),
                  ],
                  const SizedBox(height: 20),
                  if (user.isInstructor && next != null && sameDay(next.start, now)) ...[
                    InfoBanner(
                      icon: Icons.notifications_active_outlined,
                      tone: BannerTone.warning,
                      title: 'Tu clase con ${next.student} es a las ${formatTime(next.start)}',
                      subtitle: 'Toca para empezarla',
                      onTap: () => _open(context, PreLessonScreen(booking: next)),
                    ),
                    const SizedBox(height: 12),
                  ],
                  _NextClassCard(next: next, now: now, instructor: user.isInstructor),
                  const SizedBox(height: 12),
                  if (user.isInstructor)
                    ActionGrid(
                      children: [
                        ActionTile(
                          icon: Icons.play_arrow_rounded,
                          label: 'Iniciar clase',
                          description: 'GPS, velocidad y comentarios por voz',
                          primary: true,
                          onPressed: () {
                            if (next == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('No tienes clases próximas.')),
                              );
                            } else {
                              _open(context, PreLessonScreen(booking: next));
                            }
                          },
                        ),
                        ActionTile(
                          icon: Icons.calendar_month_outlined,
                          label: 'Mis próximas clases',
                          description: plural(
                            mine.where((b) => b.status == BookingStatus.booked).length,
                            'clase reservada',
                            'clases reservadas',
                          ),
                          onPressed: () => _open(context, const InstructorAgendaScreen()),
                        ),
                        ActionTile(
                          icon: Icons.route_outlined,
                          label: 'Historial',
                          description: 'Rutas y comentarios de clases pasadas',
                          onPressed: () => _open(context, const HistoryScreen()),
                        ),
                        ActionTile(
                          icon: Icons.map_outlined,
                          label: 'Progreso de alumnos',
                          description: 'Zonas que dominan y temas a mejorar',
                          onPressed: () =>
                              _open(context, ProgressScreen(studentName: demoStudent.name)),
                        ),
                      ],
                    )
                  else ...[
                    ActionTile(
                      icon: Icons.add,
                      label: 'Clases futuras',
                      description: 'Reserva o cancela clases prácticas',
                      primary: true,
                      wide: true,
                      onPressed: () => _open(context, const BookClassScreen()),
                    ),
                    const SizedBox(height: 12),
                    ActionTile(
                      icon: Icons.route_outlined,
                      label: 'Historial de clases anteriores',
                      description: 'Aquí puedes revisar tus rutas y tus comentarios',
                      wide: true,
                      onPressed: () => _open(context, const HistoryScreen()),
                    ),
                    const SizedBox(height: 12),
                    ActionTile(
                      icon: Icons.map_outlined,
                      label: 'Mapa de progreso',
                      description: 'Zonas por las que más y menos has circulado',
                      wide: true,
                      onPressed: () => _open(context, const ProgressScreen()),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Material(
                color: tokens.card,
                shape: StadiumBorder(side: BorderSide(color: tokens.glassBorder)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Avisos',
                        icon: Badge(
                          isLabelVisible: unread > 0,
                          label: Text('$unread'),
                          child: const Icon(Icons.notifications_outlined),
                        ),
                        onPressed: () => _open(context, const NoticesScreen()),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: tokens.ink,
                              foregroundColor: tokens.onInk,
                              shape: const StadiumBorder(),
                            ),
                            icon: const Icon(Icons.mic_none),
                            label: const Text('Hablar'),
                            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: scheme.inverseSurface,
                                content: const Text(
                                  'El control por voz no está disponible en la demo.',
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Ajustes y accesibilidad',
                        icon: const Icon(Icons.tune),
                        onPressed: () => _open(context, const AccessibilityScreen()),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tarjeta "Próxima clase" con la fecha en grande y cuánto falta.
class _NextClassCard extends StatelessWidget {
  const _NextClassCard({required this.next, required this.now, required this.instructor});

  final Booking? next;
  final DateTime now;
  final bool instructor;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final next = this.next;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Próxima clase',
                    style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
                if (next != null)
                  StatusChip(label: relativeDay(next.start, now), color: scheme.primary),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              next == null
                  ? 'Sin clases reservadas'
                  : '${formatDay(next.start)} · ${formatTime(next.start)}',
              style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (next != null) ...[
              const SizedBox(height: 2),
              Text(
                'con ${instructor ? next.student : next.instructor}',
                style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
