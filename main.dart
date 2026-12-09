import 'package:flutter/material.dart';

import 'home.dart';
import 'store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppStore();
  await store.load();
  runApp(AngellApp(store: store));
}

class AngellApp extends StatelessWidget {
  const AngellApp({super.key, required this.store});

  final AppStore store;

  ThemeData _theme(Brightness b) {
    final bg = b == Brightness.light ? Colors.white : const Color(0xFF191919);
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF6C5CE7),
        brightness: b,
      ),
      scaffoldBackgroundColor: bg,
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => MaterialApp(
        title: 'Angell Study',
        debugShowCheckedModeBanner: false,
        themeMode: store.dark ? ThemeMode.dark : ThemeMode.light,
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        home: HomeScreen(store: store),
      ),
    );
  }
}
