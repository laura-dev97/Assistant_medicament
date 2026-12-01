import 'package:material_ui/material_ui.dart';

import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'services/auth_service.dart';

void main() {
  runApp(const MedecineApp());
}

class MedecineApp extends StatefulWidget {
  const MedecineApp({super.key});

  @override
  State<MedecineApp> createState() => _MedecineAppState();
}

class _MedecineAppState extends State<MedecineApp> {
  final AuthService _authService = AuthService();
  String? _emailConnecte;
  bool _initialisationTerminee = false;

  @override
  void initState() {
    super.initState();
    _restaurerSession();
  }

  Future<void> _restaurerSession() async {
    final email = await _authService.sessionEnCours();
    if (!mounted) return;
    setState(() {
      _emailConnecte = email;
      _initialisationTerminee = true;
    });
  }

  void _connecter(String email) {
    setState(() => _emailConnecte = email);
  }

  Future<void> _deconnecter() async {
    await _authService.deconnecter();
    if (mounted) setState(() => _emailConnecte = null);
  }

  @override
  void dispose() {
    _authService.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Assistant Médical',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: !_initialisationTerminee
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _emailConnecte == null
          ? AuthScreen(authService: _authService, onAuthenticated: _connecter)
          : HomeScreen(onLogout: _deconnecter),
    );
  }
}
