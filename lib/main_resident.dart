import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'resident/resident_shell.dart';
import 'widgets/portal_widgets.dart';

// Web entry point for the public Residents Portal
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    anonKey: dotenv.env['SUPABASE_ANON_KEY']!,
  );

  runApp(const ResidentPortalApp());
}

class ResidentPortalApp extends StatelessWidget {
  const ResidentPortalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Barangay Poblacion II-B — Residents Portal',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: GoogleFonts.alexandria().fontFamily,
        colorScheme: ColorScheme.fromSeed(seedColor: navy, primary: navy),
        useMaterial3: true,
      ),
      home: const ResidentShell(),
    );
  }
}