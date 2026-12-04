import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class ThemeProvider extends ChangeNotifier {
  bool isDark = true;

  ThemeProvider() {
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    isDark = prefs.getBool('isDark') ?? true;
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    isDark = !isDark;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDark', isDark);
    notifyListeners();
  }
}

class SignalColors {
  static const blue = Color(0xFF00FF41);
  static const blueDeep = Color(0xFF00C853);
  static const darkBg = Color(0xFF050505);
  static const darkPanel = Color(0xFF0C0F0C);
  static const darkBar = Color(0xFF080808);
  static const bubbleMine = Color(0xFF102616);
  static const bubbleOther = Color(0xFF141414);
  static const text = Color(0xFFD7FFE0);
  static const muted = Color(0xFF6B8F71);
  static const lightBg = Color(0xFF071007);
  static const lightPanel = Color(0xFF101610);
  static const lightBubbleMine = Color(0xFF16301C);
  static const lightBubbleOther = Color(0xFF121212);
  static const lightText = Color(0xFFD7FFE0);
  static const lightMuted = Color(0xFF6B8F71);
  static const lightBar = Color(0xFF050505);
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          final dark = themeProvider.isDark;
          return MaterialApp(
            title: 'سیگنال',
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              brightness: dark ? Brightness.dark : Brightness.light,
              primaryColor: SignalColors.blue,
              colorScheme: ColorScheme.fromSeed(
                seedColor: SignalColors.blue,
                brightness: dark ? Brightness.dark : Brightness.light,
                primary: SignalColors.blue,
              ),
              useMaterial3: true,
              scaffoldBackgroundColor: dark ? SignalColors.darkBg : SignalColors.lightBg,
              appBarTheme: AppBarTheme(
                backgroundColor: dark ? SignalColors.darkBar : SignalColors.blue,
                foregroundColor: Colors.white,
                elevation: 0,
                centerTitle: false,
              ),
              floatingActionButtonTheme: const FloatingActionButtonThemeData(
                backgroundColor: SignalColors.blue,
                foregroundColor: Colors.white,
              ),
            ),
            home: const LoginScreen(),
          );
        },
      ),
    );
  }
}
