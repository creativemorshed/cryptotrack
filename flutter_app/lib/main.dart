import 'package:flutter/material.dart';
import 'core/app_state.dart';
import 'ui/home.dart';
import 'ui/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CryptoTrackApp());
}

class CryptoTrackApp extends StatefulWidget {
  const CryptoTrackApp({super.key});
  @override
  State<CryptoTrackApp> createState() => _CryptoTrackAppState();
}

class _CryptoTrackAppState extends State<CryptoTrackApp> {
  final AppState state = AppState();

  @override
  void initState() {
    super.initState();
    state.load();
  }

  @override
  void dispose() {
    state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => MaterialApp(
        title: 'CryptoTrack',
        debugShowCheckedModeBanner: false,
        themeMode: state.themeMode,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        home: state.loaded ? HomeScreen(state: state) : const Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
    );
  }
}
