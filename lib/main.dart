import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:pdfrx/pdfrx.dart';
import 'package:url_launcher/url_launcher.dart';

part 'firebase_options.dart';
part 'meet_service.dart';
part 'components.dart';
part 'validators.dart';
part 'sha256.dart';
part 'auth_service.dart';
part 'app_data.dart';
part 'auth_screens.dart';
part 'main_screens.dart';
part 'library_screens.dart';
part 'skill_screens.dart';
part 'session_screens.dart';
part 'profile_screens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: firebaseOptions);
  await MeetService.init();
  runApp(const LearnovaApp());
}

class LearnovaApp extends StatelessWidget {
  const LearnovaApp({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
      valueListenable: _lightMode,
      builder: (context, light, _) => MaterialApp(
        themeAnimationDuration: Duration.zero,
        title: 'Learnova',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          brightness: light ? Brightness.light : Brightness.dark,
          scaffoldBackgroundColor: C.bg.mode(light),
          colorScheme: ColorScheme.fromSeed(
                  seedColor: C.purple.mode(light), brightness: light ? Brightness.light : Brightness.dark)
              .copyWith(primary: C.green.mode(light), onPrimary: C.bg.mode(light), surface: C.panel.mode(light), onSurface: C.ink.mode(light)),
          textTheme: TextTheme(
              bodyMedium: TextStyle(color: C.ink.mode(light), fontSize: 14, height: 1.35),
              bodyLarge: TextStyle(color: C.ink.mode(light), fontSize: 16)),
          appBarTheme: AppBarTheme(
              backgroundColor: C.bg.mode(light),
              surfaceTintColor: Colors.transparent,
              foregroundColor: C.ink.mode(light),
              elevation: 0),
          inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: C.panel.mode(light),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide.none),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(color: C.purple.mode(light), width: 1.5)),
              errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(color: C.error.mode(light), width: 1.2)),
              focusedErrorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(color: C.error.mode(light), width: 1.5)),
              errorMaxLines: 2,
              hintStyle: TextStyle(color: C.muted.mode(light), fontSize: 13)),
          navigationRailTheme: NavigationRailThemeData(indicatorColor: C.mint.mode(light), selectedLabelTextStyle: TextStyle(color: C.green.mode(light))),
          bottomSheetTheme: BottomSheetThemeData(
              backgroundColor: C.bg.mode(light), showDragHandle: true),
        ),
        home: const SplashScreen(),
      ));
}

final _lightMode = ValueNotifier<bool>(false);

extension _ModeColor on Color {
  Color tone(BuildContext context) => mode(Theme.of(context).brightness == Brightness.light);
  Color mode(bool light) {
    if (!light) return this;
    return <Color, Color>{
      C.bg: Color(0xFFF5F7F3), C.panel: Colors.white,
      C.ink: Color(0xFF17231D), C.muted: Color(0xFF526159),
      C.green: Color(0xFF17683E), C.gold: Color(0xFF805900),
      C.lavender: Color(0xFFE8EAF4), C.mint: Color(0xFFD9F1DF),
      C.yellow: Color(0xFFFFF1BF), C.line: Color(0xFFDBE3DD),
      C.error: Color(0xFFAC3228), C.errorBg: Color(0xFFFFE7E1),
      Color(0xFFFFA898): Color(0xFFAB4232),
    }[this] ?? this;
  }
}
