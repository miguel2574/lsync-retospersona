import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'accessibility_settings.dart';
import 'settings_widgets.dart';

/// Submenú de ajustes de tamaño de botones y motricidad (reto 7).
class ButtonsSettingsScreen extends ConsumerWidget {
  const ButtonsSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(accessibilityProvider);
    final controller = ref.read(accessibilityProvider.notifier);

    return SettingsPage(
      title: 'Botones y motricidad',
      children: [
        const SettingsGroupHeader('Tamaño de los botones'),
        RadioGroup<ControlSize>(
          groupValue: settings.controlSize,
          onChanged: (value) {
            if (value != null) controller.setControlSize(value);
          },
          child: SettingsGroup(
            children: [
              for (final v in ControlSize.values)
                RadioListTile<ControlSize>(
                  value: v,
                  title: Text(v.label),
                  subtitle: Text(v.description),
                ),
            ],
          ),
        ),
        const SettingsNote('Ningún botón baja de 48 dp, ni siquiera en compacto.'),
        const SettingsGroupHeader('Vista previa'),
        SettingsGroup(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.warning_amber_rounded),
                label: const Text('Botón de ejemplo'),
              ),
            ),
          ],
        ),
        const SettingsGroupHeader('En la clase'),
        SettingsGroup(
          children: [
            SettingsSwitchTile(
              icon: Icons.accessible,
              title: 'Modo motricidad',
              subtitle: 'Dos botones gigantes, teclas de volumen, vibración y voz',
              value: settings.motorMode,
              onChanged: controller.setMotorMode,
            ),
          ],
        ),
        const SettingsNote(
          'En la clase, bajar el volumen anota una falta y subirlo, un comentario. '
          'También sirve un mando Bluetooth.',
        ),
      ],
    );
  }
}
