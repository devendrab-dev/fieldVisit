import 'package:material_ui/material_ui.dart';

import '../ui/pages/visits_page.dart';

class FieldVisitApp extends StatelessWidget {
  const FieldVisitApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Field visits',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff186c59)),
      useMaterial3: true,
    ),
    home: const VisitsPage(),
  );
}
