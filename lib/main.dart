import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ui/strings_tr.dart';
import 'ui/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: TamerlaneApp()));
}

class TamerlaneApp extends StatelessWidget {
  const TamerlaneApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: StringsTr.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(),
      home: const Scaffold(
        body: SafeArea(child: Center(child: Text(StringsTr.appTitle))),
      ),
    );
  }
}
