import 'package:flutter/material.dart' as flutter;
import 'package:material_ui/material_ui.dart' as material_ui;

import 'features/announcement/data/announcement_api.dart';
import 'features/home/presentation/pages/home_page.dart';

void main() {
  flutter.runApp(const CegOneApp());
}

class CegOneApp extends flutter.StatelessWidget {
  const CegOneApp({super.key, this.announcementApi});

  final AnnouncementApi? announcementApi;

  @override
  flutter.Widget build(flutter.BuildContext context) {
    return flutter.MaterialApp(
      localizationsDelegates: const [
        material_ui.DefaultMaterialLocalizations.delegate,
      ],
      builder: (context, child) => material_ui.ScaffoldMessenger(
        child: child ?? const flutter.SizedBox.shrink(),
      ),
      home: HomePage(announcementApi: announcementApi),
    );
  }
}
