# Arquitectura — LSync

## Visión general
LSync es una app Flutter (solo Android) para autoescuelas con dos roles: **alumno** y
**profesor**. No tiene servidor: los usuarios, las reservas, las zonas y los recorridos son datos de
demo en memoria, y los ajustes de accesibilidad se guardan en el móvil. Los mapas usan teselas de
OpenStreetMap.

| Capa | Tecnología | Uso |
|------|-----------|-----|
| App | Flutter 3 (Dart ^3.9) | Interfaz, solo Android |
| Estado | Riverpod 2 | Sesión, reservas, ajustes, zonas; los datos de demo se cambian sin tocar las pantallas |
| Persistencia | `shared_preferences` | Ajustes de accesibilidad |
| Mapas | `flutter_map` + `latlong2`, teselas de OpenStreetMap | Clase en curso y mapa de progreso |
| Voz | `flutter_tts` detrás de la interfaz `Speaker` | Confirmaciones habladas (reto 7) |
| Vibración y teclas | `HapticFeedback`, `HardwareKeyboard` | Confirmación táctil y botón físico (reto 7), sin código nativo |
| Build y tests | Docker `ghcr.io/cirruslabs/flutter:stable` | No hace falta instalar Flutter |

## Estructura

```
mobile/lib/
  app.dart            MaterialApp: tema según los ajustes, escala de texto, negrita y animaciones
  core/               tema y tokens, paletas, tramas, mapa base, voz, formato, widgets comunes
  demo/               datos de demo: usuarios, reservas, avisos, zonas y recorridos
  features/
    auth/             inicio de sesión y sesión
    home/             inicio del alumno y del profesor
    bookings/         calendario, reserva, agenda del profesor, historial
    lessons/          antes de la clase, clase en curso, resumen
    notifications/    avisos
    progress/         mapa de progreso: zonas, geometría y leyenda
    accessibility/    ajustes: modelo, controlador, menú y submenús
mobile/test/          tests de widget y unitarios
mobile/tool/          capturas de pantalla y generador de recorridos
```

## Módulos

### core
- `theme.dart`: construye el `ThemeData` a partir de `AccessibilitySettings` y expone
  `LsTokens` (`LsTokens.of(context)`): alturas de control, radio, colores de tarjeta, tinta de la
  acción principal, paleta y si el fondo es liso. **Ninguna pantalla fija tamaños ni colores a
  mano**: todo sale de los tokens, así que un ajuste cambia toda la app a la vez.
- `palette.dart`: `LsPalette` con los colores de los estados del calendario y de las zonas, una
  por tipo de visión del color.
- `patterns.dart`: `FillPattern` (liso, rayas, puntos, rejilla), `paintPattern` y `PatternBox`;
  `foregroundOn` elige texto blanco o negro según el contraste WCAG.
- `map.dart`: `LsMap`, un `FlutterMap` con teselas de OpenStreetMap y atribución.
  `mapTileUrlProvider` se anula en los tests para no usar la red.
- `speaker.dart`: interfaz `Speaker` con `TtsSpeaker` (voz en español) y `RecordingSpeaker`
  (tests).
- `widgets.dart`: piezas comunes (baldosas de acción, chips de estado con icono, círculos con icono
  o inicial, banners, cifras con etiqueta). `format.dart`: «18,4 km», plurales, «En 3 días».
- `app_background.dart`: fondo ilustrado (manchas de color y una carretera) o liso.

### demo
- `demo_data.dart`: «Autoescuela Pepe», alumno `maikol`, profesor `pepe`, reservas relativas a la
  fecha actual, avisos de cada rol y `lessonResultOf`, que genera el resumen de las clases del
  historial.
- `demo_progress.dart`: 19 zonas hexagonales con sus clases y faltas, con el nombre del barrio de
  Albacete que hay en su centro, y los recorridos de tres clases.
- `demo_streets.dart` (**generado** por `tool/routes/fetch_routes.py`): recorridos por calles
  reales calculados con OSRM. `demo_route.dart` remuestrea la vuelta de la clase cada 20 m.

### accessibility (reto 10)
`AccessibilitySettings` (inmutable) guarda tamaño de texto, negrita, lectura fácil, alto contraste,
reducir animaciones, cristal sólido, fondo liso, respuestas habladas, tipo de visión del color,
tamaño de botones y modo motricidad. `AccessibilityController` (Notifier) lo carga y guarda en
`shared_preferences`. `AccessibilityProfile` define los perfiles rápidos, y `matching` reconoce si
los ajustes actuales coinciden con uno o son «Personalizado».
La pantalla principal tiene los perfiles y una tarjeta por submenú (Texto y lectura, Pantalla,
Botones y motricidad, Color, Voz) con el resumen de su valor; cada submenú es su propia pantalla.

### bookings
`bookingsProvider` guarda las reservas en memoria; `slotsOn` calcula los huecos libres de un día.
`MonthCalendar` pinta el mes con el `DayStatus` de cada día (libre, reservada, realizada) y la
leyenda. Al terminar una clase, la reserva pasa a realizada con su `LessonResult`. El historial
abre el resumen de cada clase.

### lessons (reto 7)
- `pre_lesson_screen.dart`: dos botones grandes, «Comenzar clase» y «El alumno no ha venido».
- `active_lesson_screen.dart`: cabecera con la velocidad en grande, tiempo, distancia y faltas;
  mapa con el recorrido; panel inferior con Comentario, Falta, temas de un toque y Terminar.
  Velocidad y recorrido simulados con un `Timer` (frenazos bruscos incluidos). En modo motricidad:
  sin mapa, dos botones gigantes, teclas de volumen y antirrebote.
- `lesson_summary_screen.dart`: cifras de la clase y una tarjeta por falta o comentario.

### progress (reto 1)
- `models.dart`: `Zone` (coordenadas axiales, clases, faltas) y `ZoneLevel`, que se deriva de las
  clases y las faltas.
- `zone_geo.dart`: hexágonos de 450 m sobre Albacete (axial ↔ lat/lon, `zoneAt`, encuadre).
- `zone_map.dart`: capa `CustomPaint` sobre `LsMap` con las zonas, su semántica para lectores de
  pantalla y los recorridos; `paintZoneShape` pinta una zona con su trama, su borde y su chapa con
  icono, y la leyenda usa la misma función para que coincidan.
- `progress_screen.dart`: resumen, leyenda que filtra, mapa y detalle de la zona tocada.

## Modelo de datos
- `AppUser` (id, nombre, rol).
- `Slot` (profesor, inicio, fin) y `Booking` (alumno, profesor, inicio, fin, estado, km, faltas,
  comentarios y, si se dio en la app, su `LessonResult`).
- `LessonEvent` (falta | comentario, momento, tema, nota) y `LessonResult` (duración, km, eventos,
  frenazos bruscos).
- `Notice` (título, texto, cuándo, icono, sin leer).
- `DayStatus` (libre | reservada | realizada), derivado de las reservas.
- `Zone` y `ZoneLevel` (sin visitar | poca práctica | dominada | muchas faltas).
- `AccessibilitySettings` con `TextSize`, `ControlSize` y `ColorVision`.

## Flujos principales
1. **Acceso:** inicio de sesión (alumno o profesor) → inicio de su rol.
2. **Alumno:** Clases futuras → día → hora → confirmación → reserva. Historial → resumen de una
   clase. Mapa de progreso → nivel de la leyenda o zona del mapa.
3. **Profesor:** aviso de la clase de hoy o Iniciar clase → Comenzar clase → Falta / Comentario
   (y su tema) → Terminar con confirmación → resumen.
4. **Ajustes:** perfil rápido o submenú → el cambio se aplica al momento en toda la app y queda
   guardado.

## Decisiones de diseño

### Reto 10 · Personalización
- **Menú con submenús y perfiles rápidos** — ver primero los grupos y después las opciones reduce
  la carga cognitiva, y un perfil deja la app lista para una persona con un toque. *Descartado:*
  una pantalla larga con todas las opciones juntas.
- **Los ajustes se suman a los del sistema** — la escala de texto de la app se multiplica por la del
  móvil, y la negrita y las animaciones reducidas del sistema también cuentan.
- **Cristal sólido y fondo liso como ajustes aparte del alto contraste** — las transparencias y el
  fondo ilustrado molestan a algunas personas aunque no necesiten más contraste; el alto contraste
  los activa siempre. *Descartado:* efectos de cristal líquido en tiempo real (pesados en móviles
  modestos).

### Reto 7 · Limitaciones físicas
- **Tres tamaños de botón con 48 dp como mínimo** — es la recomendación de Android y de WCAG 2.5.8,
  y un test la comprueba en todas las pantallas con los tres tamaños. *Descartado:* un control
  continuo de tamaño, más difícil de probar.
- **Celdas del calendario de 48 dp** — la zona táctil ocupa toda la celda y las pantallas con
  calendario estrechan sus márgenes para que siete columnas quepan en 360 dp. *Descartado:* una vista
  semanal para los botones grandes.
- **Botón físico con `HardwareKeyboard`** — teclas de volumen y play/pausa de un mando Bluetooth,
  solo en modo motricidad e ignorado con un diálogo abierto; fuera del modo el volumen funciona
  como siempre. *Descartado:* código nativo para las teclas.
- **Antirrebote de 1 s** — evita faltas dobles por temblor o mandos que repiten la tecla.
  *Descartado:* confirmar cada falta con un diálogo (obliga a mirar).
- **Confirmar con un diálogo al terminar o al pulsar Atrás** — la clase no se pierde por accidente.
  *Descartado:* «mantener pulsado para terminar», más difícil con temblor.
- **Temas de un toque solo fuera del modo motricidad** — reconocer es más rápido que dictar, pero
  en modo motricidad serían objetivos pequeños. *Descartado:* un diálogo de motivo tras cada falta.

### Reto 1 · Daltonismo
- **Codificación redundante siempre visible** — color, trama, icono y texto a la vez; no molesta a
  quien no la necesita. *Descartado:* un interruptor «Mostrar texturas».
- **Calendario: número sobre color sólido y trama en una franja inferior** — el número se lee
  siempre y la trama sigue identificando el estado. *Descartado:* trama detrás del número.
- **Cinco paletas** (estándar, protanopia, deuteranopia, tritanopia, escala de grises) — en las no
  estándar, el contraste entre los colores de cada grupo es al menos 1,5, así que también se
  distinguen por luminosidad. *Descartado:* una sola opción «rojo-verde».
- **Mapa: zonas translúcidas con trama, borde e icono** — con el relleno opaco no se veían las calles;
  al aclararlo, la trama sola no bastaba, así que cada nivel tiene además un tipo de borde y un icono.
- **Leyenda como filtro y lista en texto** — permite consultar el mapa sin distinguir ningún color, y
  funciona con lector de pantalla.

### Generales
- **Sin servidor** — la app se prueba instalando un APK. Los datos de demo dependen de la fecha
  actual y la hora sale de `nowProvider` para fijarla en los tests.
- **Recorridos por calles reales generados una vez** — `tool/routes/fetch_routes.py` los calcula
  con OSRM y la app solo lee el fichero generado; un test comprueba que solo pasan por zonas
  visitadas. *Descartado:* calcular rutas en el móvil (necesitaría un servicio en línea).
- **GPS simulado** — la clase en curso avanza por una vuelta real a una velocidad de demo.
