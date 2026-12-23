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
  Widget build(BuildContext context) => MaterialApp(
        title: 'Learnova',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.light,
          scaffoldBackgroundColor: C.bg,
          colorScheme: ColorScheme.fromSeed(
                  seedColor: C.purple, brightness: Brightness.light)
              .copyWith(primary: C.purple, surface: C.bg, onSurface: C.ink),
          textTheme: const TextTheme(
              bodyMedium: TextStyle(color: C.ink, fontSize: 14, height: 1.35),
              bodyLarge: TextStyle(color: C.ink, fontSize: 16)),
          appBarTheme: const AppBarTheme(
              backgroundColor: C.bg,
              surfaceTintColor: Colors.transparent,
              foregroundColor: C.ink,
              elevation: 0),
          inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: Colors.white,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide.none),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: const BorderSide(color: C.purple, width: 1.5)),
              errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: const BorderSide(color: C.error, width: 1.2)),
              focusedErrorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: const BorderSide(color: C.error, width: 1.5)),
              errorMaxLines: 2,
              hintStyle: const TextStyle(color: C.muted, fontSize: 13)),
          bottomSheetTheme: const BottomSheetThemeData(
              backgroundColor: C.bg, showDragHandle: true),
        ),
        home: const SplashScreen(),
      );
}
