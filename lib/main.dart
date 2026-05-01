import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/intro_carousel_screen.dart';
import 'theme/theme.dart';
import 'theme/tokens.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: SemaColors.bg,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const SemaApp());
}

class SemaApp extends StatelessWidget {
  const SemaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'sema',
      theme: SemaTheme.light(),
      home: const IntroCarouselScreen(),
    );
  }
}
