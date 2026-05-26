import 'package:flutter/material.dart';
import 'stadium_theme.dart';
import 'home_screen.dart';
import 'sign_in_screen.dart';
import 'services/api_service.dart';

void main() async {
  // Ensure Flutter binding is initialized
  WidgetsFlutterBinding.ensureInitialized();
  
  // Bootstrap backend sessions
  await ApiService.init();
  
  runApp(const SmartStadiumApp());
}

class SmartStadiumApp extends StatelessWidget {
  const SmartStadiumApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Stadium Parking Tracker',
      debugShowCheckedModeBanner: false,
      
      // Enforce exclusive high-fidelity light theme
      theme: StadiumTheme.getLightTheme(),
      themeMode: ThemeMode.light,
      
      // Dynamically load screen based on authentication state
      home: ApiService.isAuthenticated() ? const HomeScreen() : const SignInScreen(),
    );
  }
}
