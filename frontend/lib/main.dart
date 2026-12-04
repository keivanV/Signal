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
  static const blue = Color(0xFF2AABEE);
  static const blueDeep = Color(0xFF229ED9);
  static const darkBg = Color(0xFF0E1621);
  static const darkPanel = Color(0xFF17212B);
  static const darkBar = Color(0xFF17212B);
  static const bubbleMine = Color(0xFF2B5278);
  static const bubbleOther = Color(0xFF182533);
  static const text = Color(0xFFE4ECF2);
  static const muted = Color(0xFF8B9BA8);
  static const lightBg = Color(0xFFF3F8FC);
  static const lightPanel = Color(0xFFFFFFFF);
  static const lightBubbleMine = Color(0xFFD7F0FF);
  static const lightBubbleOther = Color(0xFFFFFFFF);
  static const lightText = Color(0xFF173042);
  static const lightMuted = Color(0xFF6E8294);
  static const lightBar = Color(0xFF2AABEE);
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
