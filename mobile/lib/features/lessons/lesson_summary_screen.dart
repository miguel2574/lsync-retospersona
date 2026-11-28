import 'package:flutter/material.dart';

import '../../core/dates.dart';
import '../../core/format.dart';
import '../../core/widgets.dart';
import '../bookings/models.dart';
import 'models.dart';

/// Pantalla 11: resumen de la clase con sus cifras y cada falta o comentario.
/// Se abre al terminar una clase y desde el historial.
class LessonSummaryScreen extends StatelessWidget {
  const LessonSummaryScreen({
    super.key,
    required this.booking,
    required this.result,
    this.fromHistory = false,
  });

  final Booking booking;
  final LessonResult result;

  /// Si se abre desde el historial, el botón vuelve a él; si no, al inicio.
  final bool fromHistory;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Resumen de la clase')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${booking.student} · ${formatLessonLength(result.duration)}',
                    style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    '${formatDay(booking.start)} · con ${booking.instructor}',
                    style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 14),
                  // Wrap: con texto grande las cifras bajan de línea en vez de cortarse.
                  Wrap(
                    spacing: 28,
                    runSpacing: 12,
                    children: [
                      StatValue(label: 'Distancia', value: formatKm(result.km), large: true),
                      StatValue(
                        label: 'Velocidad media',
                        value: '${result.averageSpeed.round()} km/h',
                        large: true,
                      ),
                      StatValue(label: 'Bruscos', value: '${result.harshBrakes}', large: true),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Semantics(
              header: true,
              child: Text(
                'Comentarios y faltas',
                style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              '${plural(result.faults, 'falta', 'faltas')} · '
              '${plural(result.comments, 'comentario', 'comentarios')}',
              style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(height: 12),
          if (result.events.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('No se anotó nada en esta clase.'),
              ),
            ),
          for (final e in result.events)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _EventCard(event: e, clock: booking.start.add(e.at)),
            ),
          const SizedBox(height: 4),
          FilledButton(
            onPressed: fromHistory
                ? () => Navigator.pop(context)
                : () => Navigator.of(context).popUntil((route) => route.isFirst),
            child: Text(fromHistory ? 'Volver al historial' : 'Volver al inicio'),
          ),
        ],
      ),
    );
  }
}

/// Una falta o un comentario: tipo (con icono, color y palabra), hora, tema y nota.
class _EventCard extends StatelessWidget {
  const _EventCard({required this.event, required this.clock});

  final LessonEvent event;
  final DateTime clock;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final isFault = event.kind == EventKind.fault;
    final meta = [formatTime(clock), ?event.topic].join(' · ');

    return Semantics(
      container: true,
      label: '${event.label}, $meta${event.note == null ? '' : '. ${event.note}'}',
      excludeSemantics: true,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  StatusChip(
                    label: event.label,
                    icon: isFault ? Icons.warning_amber_rounded : Icons.chat_bubble_outline,
                    color: isFault ? scheme.error : scheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      meta,
                      style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
              if (event.note != null) ...[
                const SizedBox(height: 10),
                Text(event.note!, style: text.bodyLarge),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
