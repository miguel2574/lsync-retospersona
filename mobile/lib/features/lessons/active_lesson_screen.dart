import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../core/format.dart';
import '../../core/map.dart';
import '../../core/speaker.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../demo/demo_route.dart';
import '../accessibility/accessibility_settings.dart';
import '../bookings/bookings_provider.dart';
import '../bookings/models.dart';
import 'lesson_summary_screen.dart';
import 'models.dart';

/// Pantalla 10: clase en curso. La velocidad y el recorrido son simulados (demo sin GPS real).
class ActiveLessonScreen extends ConsumerStatefulWidget {
  const ActiveLessonScreen({super.key, required this.booking});

  final Booking booking;

  @override
  ConsumerState<ActiveLessonScreen> createState() => _ActiveLessonScreenState();
}

class _ActiveLessonScreenState extends ConsumerState<ActiveLessonScreen> {
  final _mapController = MapController();
  Timer? _timer;
  Timer? _debounce;
  bool _debouncing = false;
  Duration _elapsed = Duration.zero;
  double _km = 0;
  double _lastSpeed = 30;
  int _harshBrakes = 0;
  final _events = <LessonEvent>[];
  String _notice = '';

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() {
        _elapsed += const Duration(seconds: 1);
        _km += _speed / 3600;
        // Un frenazo brusco: la velocidad cae más de 10 km/h en un segundo.
        if (_lastSpeed - _speed > 10) _harshBrakes++;
        _lastSpeed = _speed;
      });
      if (!ref.read(accessibilityProvider).motorMode) {
        _mapController.move(_currentPoint, 16);
      }
    });
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _timer?.cancel();
    _debounce?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  /// Progreso del recorrido simulado, de 0 a 1.
  double get _progress => (_km / demoRouteKm).clamp(0.0, 1.0).toDouble();

  /// Punto del recorrido de demo por el que va la clase.
  LatLng get _currentPoint => demoRoute[(_progress * (demoRoute.length - 1)).round()];

  /// Velocidad simulada en km/h, con un frenazo cada 47 segundos.
  double get _speed {
    final s = _elapsed.inSeconds;
    final cruise = 30 + 20 * math.sin(s / 9);
    return s > 0 && s % 47 == 0 ? cruise * 0.5 : cruise;
  }

  /// Botón físico en modo motricidad: bajar volumen o play/pausa anota falta y subir
  /// volumen, comentario. Con el diálogo de terminar abierto la pantalla no es la actual
  /// y las teclas no hacen nada.
  bool _onKey(KeyEvent event) {
    if (!ref.read(accessibilityProvider).motorMode) return false;
    if (event is! KeyDownEvent) return false;
    if (ModalRoute.of(context)?.isCurrent != true) return false;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.audioVolumeDown || key == LogicalKeyboardKey.mediaPlayPause) {
      _add(EventKind.fault);
      return true;
    }
    if (key == LogicalKeyboardKey.audioVolumeUp) {
      _add(EventKind.comment);
      return true;
    }
    return false;
  }

  String _noticeFor(LessonEvent e) {
    final what = e.kind == EventKind.fault ? 'Falta anotada' : 'Comentario anotado';
    return '$what a las ${formatElapsed(e.at)}${e.topic == null ? '' : ' · ${e.topic}'}';
  }

  void _add(EventKind kind) {
    final motorMode = ref.read(accessibilityProvider).motorMode;
    // Antirrebote del modo motricidad: evita faltas dobles por temblor, vengan de un toque
    // o de una tecla. Sin vibración ni voz si se ignora.
    if (motorMode) {
      if (_debouncing) return;
      _debouncing = true;
      _debounce?.cancel();
      _debounce = Timer(const Duration(seconds: 1), () => _debouncing = false);
    }
    final event = LessonEvent(kind: kind, at: _elapsed);
    setState(() {
      _events.add(event);
      _notice = _noticeFor(event);
    });
    final isFault = kind == EventKind.fault;
    unawaited(isFault ? HapticFeedback.heavyImpact() : HapticFeedback.mediumImpact());
    if (ref.read(accessibilityProvider).spokenReplies) {
      final faults = _events.where((e) => e.kind == EventKind.fault).length;
      final text = isFault
          ? 'Falta anotada. Llevas $faults ${faults == 1 ? 'falta' : 'faltas'}.'
          : 'Comentario anotado.';
      unawaited(ref.read(speakerProvider).speak(text));
    }
  }

  /// Pone (o quita, si ya lo tenía) un tema a la última anotación.
  void _tagLast(String topic) {
    if (_events.isEmpty) return;
    final last = _events.last;
    setState(() {
      _events[_events.length - 1] = last.withTopic(last.topic == topic ? null : topic);
      _notice = _noticeFor(_events.last);
    });
    unawaited(HapticFeedback.selectionClick());
  }

  Future<void> _finish() async {
    final end = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Terminar la clase?'),
        content: const Text(
          'Se dejará de grabar. El alumno podrá revisar el recorrido, sus faltas y los '
          'comentarios en su historial.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Seguir')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Terminar'),
          ),
        ],
      ),
    );
    if (end != true || !mounted) return;
    _timer?.cancel();
    final result = LessonResult(
      duration: _elapsed,
      km: _km,
      events: List.of(_events),
      harshBrakes: _harshBrakes,
    );
    ref.read(bookingsProvider.notifier).complete(widget.booking.id, result);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(
        builder: (_) => LessonSummaryScreen(booking: widget.booking, result: result),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = LsTokens.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final faults = _events.where((e) => e.kind == EventKind.fault).length;
    final motorMode = ref.watch(accessibilityProvider).motorMode;
    final index = (_progress * (demoRoute.length - 1)).round();
    final current = demoRoute[index];
    final done = demoRoute.sublist(0, index + 1);
    final speed = _speed.round();
    // Sobre el mapa, las superficies van casi opacas para que se lean sobre cualquier tesela.
    final panelColor = tokens.cardOpaque.withValues(alpha: motorMode ? 1 : 0.94);
    final panelShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(tokens.radius),
      side: BorderSide(color: tokens.hairline),
    );

    final header = Material(
      color: panelColor,
      shape: panelShape,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Clase con ${widget.booking.student}',
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                ExcludeSemantics(child: Icon(Icons.gps_fixed, size: 16, color: scheme.primary)),
                const SizedBox(width: 4),
                Text('GPS simulado (demo)', style: text.bodySmall?.copyWith(color: scheme.primary)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Semantics(
                  label: 'Velocidad: $speed km/h',
                  excludeSemantics: true,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '$speed',
                        style: text.displaySmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurface,
                          letterSpacing: -1,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text('km/h', style: text.titleSmall),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatValue(label: 'Tiempo', value: formatElapsed(_elapsed), center: true),
                ),
                Expanded(
                  child: StatValue(label: 'Distancia', value: formatKm(_km), center: true),
                ),
                Expanded(
                  child: StatValue(label: 'Faltas', value: '$faults', center: true),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    // En modo motricidad la ayuda la da la fila del botón físico.
    final Widget? noticeLine = _notice.isEmpty && motorMode
        ? null
        : Semantics(
            liveRegion: true,
            child: _notice.isEmpty
                ? Text(
                    'Pulsa Comentario o Falta para anotar.',
                    textAlign: TextAlign.center,
                    style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                  )
                : DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Text(
                        _notice,
                        textAlign: TextAlign.center,
                        style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
          );

    // Icono encima del texto: el botón es la mitad del ancho y así la palabra cabe entera.
    Widget annotateButton({
      required bool big,
      required String label,
      required IconData icon,
      required Color background,
      required Color foreground,
      required String hint,
      required VoidCallback onPressed,
    }) => Semantics(
      hint: motorMode ? hint : null,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          textStyle: big ? text.headlineSmall : text.titleMedium,
          minimumSize: Size(64, tokens.primaryActionHeight),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        ),
        onPressed: onPressed,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: big ? 48 : 26),
            SizedBox(height: big ? 8 : 4),
            Text(label, maxLines: 1, overflow: TextOverflow.visible, softWrap: false),
          ],
        ),
      ),
    );

    Widget commentButton({required bool big}) => annotateButton(
      big: big,
      label: 'Comentario',
      icon: Icons.chat_bubble_outline,
      background: scheme.primaryContainer,
      foreground: scheme.onPrimaryContainer,
      hint: 'También con subir el volumen',
      onPressed: () => _add(EventKind.comment),
    );

    Widget faultButton({required bool big}) => annotateButton(
      big: big,
      label: 'Falta',
      icon: Icons.warning_amber_rounded,
      background: scheme.errorContainer,
      foreground: scheme.onErrorContainer,
      hint: 'También con bajar el volumen',
      onPressed: () => _add(EventKind.fault),
    );

    final finishButton = SizedBox(
      height: tokens.controlHeight,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(backgroundColor: tokens.ink, foregroundColor: tokens.onInk),
        icon: const Icon(Icons.stop_rounded),
        label: const Text('Terminar clase'),
        onPressed: _finish,
      ),
    );

    // Temas de un toque para la última anotación: reconocer es más rápido que dictar.
    // En modo motricidad no se ofrecen (son objetivos pequeños y obligan a mirar).
    final topics = _events.isEmpty || motorMode
        ? null
        : SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final t in lessonTopics)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(t),
                      showCheckmark: true,
                      color: WidgetStateProperty.resolveWith(
                        (states) =>
                            states.contains(WidgetState.selected) ? scheme.primaryContainer : null,
                      ),
                      checkmarkColor: scheme.onPrimaryContainer,
                      side: BorderSide(
                        color: _events.last.topic == t ? scheme.primary : tokens.hairline,
                      ),
                      selected: _events.last.topic == t,
                      onSelected: (_) => _tagLast(t),
                    ),
                  ),
              ],
            ),
          );

    final panel = Material(
      color: panelColor,
      shape: panelShape,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (noticeLine != null) ...[noticeLine, const SizedBox(height: 12)],
            if (topics != null) ...[topics, const SizedBox(height: 12)],
            if (!motorMode) ...[
              Row(
                children: [
                  Expanded(child: commentButton(big: false)),
                  const SizedBox(width: 12),
                  Expanded(child: faultButton(big: false)),
                ],
              ),
              const SizedBox(height: 12),
            ],
            finishButton,
            if (motorMode) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  ExcludeSemantics(
                    child: Icon(Icons.settings_remote_outlined, color: scheme.primary),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Botón físico: volumen − falta · volumen + comentario',
                      style: text.bodyMedium,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );

    return PopScope(
      // Salir con el botón Atrás no puede perder la clase: pregunta igual que Terminar.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _finish();
      },
      child: Scaffold(
        body: Stack(
          children: [
            if (!motorMode)
              Positioned.fill(
                child: ExcludeSemantics(
                  child: LsMap(
                    key: const Key('route'),
                    mapController: _mapController,
                    initialCenter: demoRoute.first,
                    initialZoom: 16,
                    interactive: false,
                    children: [
                      PolylineLayer(
                        polylines: [
                          Polyline(
                            points: demoRoute,
                            color: scheme.primary.withValues(alpha: 0.3),
                            strokeWidth: 5,
                          ),
                          if (done.length > 1)
                            Polyline(
                              points: done,
                              color: scheme.primary,
                              strokeWidth: 6,
                              borderColor: Colors.white,
                              borderStrokeWidth: 2,
                            ),
                        ],
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: current,
                            width: 22,
                            height: 22,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: scheme.primary,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 4),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    header,
                    const SizedBox(height: 12),
                    if (motorMode)
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: commentButton(big: true)),
                            const SizedBox(height: 16),
                            Expanded(child: faultButton(big: true)),
                          ],
                        ),
                      )
                    else
                      const Spacer(),
                    const SizedBox(height: 12),
                    panel,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
