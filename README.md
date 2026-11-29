# LSync

App móvil de autoescuela para **alumnos y profesores**, desarrollada para la asignatura
Interacción Persona-Ordenador I (UCLM). El alumno reserva sus clases prácticas y revisa cómo le
fueron; el profesor gestiona su agenda y lleva la clase dentro del coche con una interfaz pensada
para usarse casi sin mirar.

La app implementa tres retos de **La Persona**:

| Reto | Qué resuelve en LSync |
|------|------------------------|
| **10 · Personalización** | Perfiles rápidos y ajustes de texto, pantalla, botones, color y voz que cambian toda la app al momento y se guardan |
| **7 · Limitaciones físicas** | Tres tamaños de botón (nunca por debajo de 48 dp) y un modo motricidad para anotar la clase con botones gigantes o botones físicos, con confirmación por vibración y voz |
| **1 · Daltonismo** | Ningún estado depende solo del color: trama, borde, icono y texto, cinco paletas y una leyenda que filtra y lista en texto |

Es una app Flutter con **datos de demo en memoria**: no necesita servidor. Los mapas usan
teselas de OpenStreetMap, así que necesitan conexión a internet.

## Acceso de demo

Al abrir la app aparece el inicio de sesión de «Autoescuela Pepe»:

| Usuario | Rol | Contraseña |
|---------|-----|------------|
| `maikol` | Alumno | `demo` |
| `pepe` | Profesor | `demo` |

Las fechas de las clases de demo son relativas al día actual: el profesor siempre tiene una clase
hoy por la tarde y el alumno una dentro de unos días.

## Qué se puede hacer

**Alumno**
- Ver su próxima clase y cuántas le quedan en el bono.
- **Clases futuras:** calendario del mes con los días libres, reservados y realizados; elegir día
  y hora y confirmar la reserva.
- **Historial:** cada clase realizada con sus km, faltas y comentarios; al tocarla se abre su
  **resumen** (distancia, velocidad media, frenazos bruscos y cada falta o comentario con su hora,
  tema y nota).
- **Mapa de progreso:** mapa real de Albacete dividido en 19 zonas según lo que ha practicado en
  cada una, con los recorridos de sus clases por las calles reales.
- **Avisos** y **Ajustes y accesibilidad** desde la barra inferior.

**Profesor**
- Aviso de la clase de hoy («Toca para empezarla») y su agenda en **Mis próximas clases**.
- **Iniciar clase:** «Comenzar clase» o «El alumno no ha venido». Durante la clase, mapa con el
  recorrido, velocidad, tiempo, distancia y faltas; botones **Comentario** y **Falta**, temas de un
  toque (Retrovisores, Rotondas, Frenado…) y **Terminar clase** con confirmación. Al terminar se
  abre el resumen y la clase pasa al historial del alumno.
- **Historial** y **Progreso de alumnos** (el mismo mapa de progreso, del alumno).

> El GPS de la clase en curso es **simulado**: el coche recorre una vuelta real por el centro de
> Albacete a una velocidad de demo. El botón «Hablar» es solo visual.

## Los tres retos

### Reto 10 · Personalización
**Problema.** La misma interfaz no sirve igual a una persona mayor, a alguien con baja visión o a
quien necesita leer con calma.

**Solución.** *Ajustes y accesibilidad* tiene arriba cuatro **perfiles rápidos** (Estándar, Baja
visión, Motricidad y Lectura fácil) y debajo un **menú con un submenú por tipo de ajuste**, cada uno
con el resumen de su valor actual:

- *Texto y lectura:* tamaño (pequeño a muy grande), negrita y lectura fácil (más interlineado).
- *Pantalla:* alto contraste, reducir animaciones, cristal sólido y fondo liso.
- *Botones y motricidad:* tamaño de los botones y modo motricidad (reto 7).
- *Color:* tipo de visión del color (reto 1).
- *Voz:* respuestas habladas.

Todo se aplica al instante en todas las pantallas y se guarda (`shared_preferences`).

**Cómo verlo.** Entra como `maikol`, abre Ajustes (icono de la derecha de la barra inferior) y
elige «Baja visión», o cambia el tamaño del texto. Cierra y abre la app: se mantiene.

**Código.** `lib/features/accessibility/` (modelo `AccessibilitySettings`, controlador, menú y
submenús) y `lib/core/theme.dart` (el tema y los tokens `LsTokens` se calculan a partir de los
ajustes).

### Reto 7 · Limitaciones físicas
**Problema.** Acertar en botones pequeños es difícil con temblor o poca precisión, y en el coche
el profesor no puede mirar la pantalla para anotar una falta.

**Solución.**
- *Ajustes → Botones y motricidad:* botones **Compactos, Normales o Grandes**. Ningún objetivo
  táctil baja de **48 dp** con ningún ajuste; las celdas del calendario ocupan toda la casilla.
- **Modo motricidad** en la clase: el mapa desaparece y quedan dos botones gigantes,
  *Comentario* y *Falta* (este abajo, cerca del pulgar).
- **Botón físico:** bajar volumen o play/pausa = Falta; subir volumen = Comentario (también con un
  mando Bluetooth). Un **antirrebote de 1 s** evita faltas dobles por temblor.
- Cada anotación **vibra** (más fuerte la falta) y, con respuestas habladas, se **confirma por
  voz** («Falta anotada. Llevas 2 faltas.»).
- Salir de la clase con el botón Atrás pide confirmación, igual que «Terminar clase».

**Cómo verlo.** Entra como `pepe`, elige el perfil «Motricidad» (o actívalo en *Botones y
motricidad*), pulsa el aviso de la clase de hoy → *Comenzar clase* y anota con la pantalla y con
las teclas de volumen.

**Código.** `lib/features/lessons/active_lesson_screen.dart`, `lib/core/speaker.dart` (voz) y los
tamaños en `LsTokens` (`controlHeight`, `primaryActionHeight`, `iconSize`).

### Reto 1 · Daltonismo
**Problema.** Si el estado de un día o de una zona solo se distingue por el color, una persona
con daltonismo no puede leer el calendario ni el mapa.

**Solución.** Cada estado se codifica a la vez con **color, trama, icono y texto**:
- **Calendario** (*Clases futuras*, *Mis próximas clases*): libre (liso, +), reservada (rayas,
  calendario) y realizada (puntos, ✓). El número va siempre sobre color sólido para leerse bien y
  la trama ocupa una franja inferior. La leyenda usa las mismas muestras.
- **Mapa de progreso:** cuatro niveles con tres pistas que no dependen del color:

  | Nivel | Trama | Borde | Icono |
  |-------|-------|-------|-------|
  | Sin visitar | sin relleno | punteado | ? |
  | Poca práctica | puntos | discontinuo | ↗ |
  | Dominada | lisa | continuo | ✓ |
  | Muchas faltas | rejilla | doble | ⚠ |

  La **leyenda es un filtro**: al tocar un nivel solo se resaltan sus zonas y debajo aparece la
  lista de esas zonas en texto.
- **Paletas** en *Ajustes → Color*: estándar, protanopia, deuteranopia, tritanopia y escala de
  grises (acromatopsia).

**Cómo verlo.** Entra como `maikol`, abre *Clases futuras* y *Mapa de progreso*, cambia la paleta
en *Ajustes → Color* y toca un nivel de la leyenda del mapa.

**Código.** `lib/core/palette.dart` (paletas), `lib/core/patterns.dart` (tramas),
`lib/features/bookings/month_calendar.dart` y `day_status.dart`, `lib/features/progress/`.

## Descargar

El APK listo para instalar está en la última
[release](https://github.com/miguel2574/lsync-retospersona/releases/latest): descarga
`lsync.apk` en un móvil Android e instálalo (hay que permitir instalar apps de orígenes
desconocidos). Funciona en móviles con procesador ARM de 64 bits, que son casi todos.

## Cómo ejecutarla

Para compilarla tú mismo no hace falta instalar Flutter: todo se ejecuta en Docker (imagen
`ghcr.io/cirruslabs/flutter:stable`). Necesitas Docker Desktop, Git Bash (en Windows) y un móvil
Android o un emulador. Los comandos se lanzan desde `mobile/`.

```bash
cd mobile

# Dependencias
MSYS_NO_PATHCONV=1 docker run --rm -v "$(pwd -W):/work" -w /work -v lsync-pub-cache:/root/.pub-cache ghcr.io/cirruslabs/flutter:stable flutter pub get

# APK de depuración (unos 3 minutos la primera vez)
MSYS_NO_PATHCONV=1 docker run --rm --memory 4g -v "$(pwd -W):/work" -w /work -v lsync-pub-cache:/root/.pub-cache -v lsync-gradle-cache:/root/.gradle ghcr.io/cirruslabs/flutter:stable bash -c "flutter pub get >/dev/null && flutter build apk --debug --target-platform android-arm64,android-x64"
```

En Linux o macOS, cambia `$(pwd -W)` por `$(pwd)` y quita `MSYS_NO_PATHCONV=1`. Con Flutter
instalado basta con `flutter pub get` y `flutter build apk --debug` (o `flutter run`).

El APK queda en `mobile/build/app/outputs/flutter-apk/app-debug.apk`.

- **En un móvil:** cópialo al teléfono e instálalo (hay que permitir instalar apps de orígenes
  desconocidos).
- **En un emulador:** arranca un AVD (por ejemplo, un Pixel con API 34 x86_64) y ejecuta
  `adb install -r build/app/outputs/flutter-apk/app-debug.apk`. Si ya estaba instalada con otra
  firma, antes `adb uninstall es.lsync.lsync`.

### Tests y análisis

```bash
cd mobile
MSYS_NO_PATHCONV=1 docker run --rm -v "$(pwd -W):/work" -w /work -v lsync-pub-cache:/root/.pub-cache ghcr.io/cirruslabs/flutter:stable bash -c "flutter pub get >/dev/null && flutter test"
MSYS_NO_PATHCONV=1 docker run --rm -v "$(pwd -W):/work" -w /work -v lsync-pub-cache:/root/.pub-cache ghcr.io/cirruslabs/flutter:stable bash -c "flutter pub get >/dev/null && dart format -l 100 lib test && flutter analyze"
```

Hay tests de widget de cada pantalla y de cada reto, por ejemplo:
`personalization_test.dart` y `settings_*_test.dart` (reto 10), `tap_targets_test.dart` (ningún
objetivo táctil por debajo de 48 dp, con los tres tamaños) y `motor_mode_test.dart` (reto 7),
`palette_test.dart`, `calendar_patterns_test.dart` y `zone_map_test.dart` (reto 1).

### Herramientas

- **Capturas de todas las pantallas** con fuentes reales (útiles para documentar):
  `flutter test --update-goldens tool/screenshots/screenshots_test.dart` → `tool/screenshots/out/`.
- **Recorridos por calles reales:** `python tool/routes/fetch_routes.py` vuelve a generar
  `lib/demo/demo_streets.dart` con el enrutador OSRM (datos de OpenStreetMap). La app no lo llama:
  solo usa el fichero generado.

## Documentación

- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md): cómo está construida la app, sus módulos, el modelo
  de datos y las decisiones de diseño de cada reto.
- [mobile/README.md](mobile/README.md): estructura del código y detalles de compilación.

## Créditos

Mapas y recorridos: © colaboradores de [OpenStreetMap](https://www.openstreetmap.org/copyright)
(ODbL), rutas calculadas con [OSRM](https://project-osrm.org/).
