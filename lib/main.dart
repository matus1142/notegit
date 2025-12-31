// lib/main.dart
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'ffi/native_bridge.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize database
  final bridge = NativeBridge();
  final appDir = await getApplicationDocumentsDirectory();
  final dbPath = path.join(appDir.path, 'notes.db');
  bridge.initDatabase(dbPath);

  // Initialize git sync
  // final repoPath = path.join(appDir.path, 'notes_repo');
  final repoPath = path.join(appDir.path, 'backup_data_notegit');
  bridge.initGitSync(repoPath);

  runApp(NotesApp(bridge: bridge));
}

class NotesApp extends StatelessWidget {
  final NativeBridge bridge;

  const NotesApp({Key? key, required this.bridge}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Notes App',
      theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true),
      darkTheme: ThemeData.dark(useMaterial3: true),
      home: HomeScreen(bridge: bridge),
    );
  }
}
