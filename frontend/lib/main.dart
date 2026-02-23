import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'screens/workspace_screen.dart';

void main() {
  runApp(const GeminiNexusApp());
}

class GeminiNexusApp extends StatelessWidget {
  const GeminiNexusApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gemini Nexus Notebook',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.deepPurple,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF1E1E1E),
        colorScheme: ColorScheme.dark(
          primary: Colors.deepPurple,
          secondary: Colors.purpleAccent,
        ),
      ),
      home: const WorkspaceScreen(),
    );
  }
}