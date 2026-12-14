import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'src/app.dart';
import 'src/services/hamsat_supabase.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: HamsatSupabase.projectUrl,
    publishableKey: HamsatSupabase.publishableKey,
  );
  runApp(const HamsatApp());
}
