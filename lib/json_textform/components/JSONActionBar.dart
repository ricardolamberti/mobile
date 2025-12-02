import 'package:astor_mobile/model/astorSchema.dart';
import 'package:flutter/material.dart';

import '../JSONForm.dart';
import '../models/components/AvaliableWidgetTypes.dart';
import 'JSONButton.dart';
import 'JSONDropDownButton.dart';

typedef OnChange = void Function(bool value);

class JSONActionBar extends StatelessWidget {
  final AstorComponente schema;
  final OnChange? onSaved;
  final OnPressed onPressed;
  final OnBuildBody onBuildBody;

  const JSONActionBar({
    super.key,
    required this.schema,
    required this.onBuildBody,
    required this.onPressed,
    this.onSaved,
  });

  @override
  Widget build(BuildContext context) {
    if (!schema.visible) {
      return const SizedBox.shrink();
    }

    // hijos reales del action bar (ignoro "end")
    final allActions = schema.components
        .where((c) => c.type != 'end' && c.visible)
        .toList();

    if (allActions.isEmpty) {
      return const SizedBox.shrink();
    }

    final bool alignRight =
    schema.classResponsive.contains('pull-right');

    // Separo acciones:
    // - dropdowns que ya vienen del backend
    // - botones simples
    final dropdownActions = allActions
        .where((a) =>
    a.widget == WidgetType.dropdown || a.type == 'dropdown')
        .toList();

    final simpleActions = allActions
        .where((a) =>
    !(a.widget == WidgetType.dropdown || a.type == 'dropdown'))
        .toList();

    // --- Cálculo dinámico según ancho disponible ----------------------
    final textStyle =
        Theme.of(context).textTheme.labelLarge ?? const TextStyle(fontSize: 14);

    // Ancho total disponible dentro del Row (resto padding horizontal del Row)
    final double totalWidth =
        MediaQuery.of(context).size.width - 24.0; // 12 + 12 del padding

    final List<AstorComponente> primaryActions = [];
    final List<AstorComponente> overflowActions = [];

    double usedWidth = 0;

    for (int i = 0; i < simpleActions.length; i++) {
      final action = simpleActions[i];
      final label = _labelForAction(action);
      final double buttonWidth =
      _estimateButtonWidth(label, textStyle); // estimación

      // ¿Quedan más acciones después de esta?
      final bool moreAfter = i < simpleActions.length - 1;
      // Si quedan más, reservo espacio para el icono de tres puntos (~40)
      final double reservedForOverflowIcon = moreAfter ? 40.0 : 0.0;

      // ¿Entra este botón + posible icono de overflow?
      if (usedWidth + buttonWidth + reservedForOverflowIcon <= totalWidth) {
        primaryActions.add(action);
        usedWidth += buttonWidth;
      } else {
        // Esta y las siguientes van al overflow
        overflowActions.addAll(simpleActions.sublist(i));
        break;
      }
    }

    // Si ninguna fue primaria (pantalla MUY chica), al menos una:
    if (primaryActions.isEmpty && simpleActions.isNotEmpty) {
      primaryActions.add(simpleActions.first);
      overflowActions
          .clear(); // las demás se recalculan abajo
      if (simpleActions.length > 1) {
        overflowActions.addAll(simpleActions.sublist(1));
      }
    }

    final List<Widget> children = [];

    // Botones primarios
    for (final action in primaryActions) {
      children.add(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: JSONButton(
            schema: action,
            onPressed: onPressed,
            onSaved: (v) {
              action.value = v;
              if (onSaved != null && v is bool) {
                onSaved!(v);
              }
            },
          ),
        ),
      );
    }

    // Dropdowns enviados por el backend (Acciones, etc.)
    for (final action in dropdownActions) {
      children.add(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: JSONDropDownButton(
            schema: action,
            onPressed: onPressed,
            onBuildBody: onBuildBody,
          ),
        ),
      );
    }

    // Menú de tres puntos para overflow
    if (overflowActions.isNotEmpty) {
      children.add(
        PopupMenuButton<AstorComponente>(
          icon: const Icon(Icons.more_vert),
          itemBuilder: (context) {
            return overflowActions.map((action) {
              final label = _labelForAction(action);
              return PopupMenuItem<AstorComponente>(
                value: action,
                child: Text(label),
              );
            }).toList();
          },
          onSelected: (action) {
            onPressed(action, context);
          },
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.max,
        mainAxisAlignment:
        alignRight ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: children,
      ),
    );
  }

  String _labelForAction(AstorComponente action) {
    if (action.labelRight.isNotEmpty) return action.labelRight;
    if (action.label.isNotEmpty) return action.label;
    if (action.title.isNotEmpty) return action.title;
    return action.name;
  }

  double _estimateButtonWidth(String label, TextStyle style) {
    // cálculo rápido, suficiente para decidir cuántos entran
    const double baseWidth = 150; // padding + icono
    const double perChar = 6;    // ancho aproximado por caracter
    final double w = baseWidth + label.length * perChar;
    return w.clamp(90, 180); // límites razonables
  }
}
