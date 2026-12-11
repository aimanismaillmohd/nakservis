import 'package:material_ui/material_ui.dart';

/// Icon for a catalogue category's `icon` key (the seeded catalogue uses slugs).
IconData categoryIcon(String? key) => switch (key) {
      'aircond' => Icons.ac_unit,
      'plumbing' => Icons.plumbing,
      'electrical' => Icons.electrical_services,
      'cleaning' => Icons.cleaning_services,
      'renovation' => Icons.format_paint_outlined,
      'pest-control' => Icons.pest_control_outlined,
      _ => Icons.home_repair_service_outlined,
    };
