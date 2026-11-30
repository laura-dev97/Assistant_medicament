import 'package:material_ui/material_ui.dart';

import '../services/local_auth_service.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    required this.authService,
    required this.onAuthenticated,
    super.key,
  });

  final LocalAuthService authService;
  final ValueChanged<String> onAuthenticated;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nomController = TextEditingController();
  final _prenomController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _creationCompte = false;
  bool _motDePasseVisible = false;
  bool _enCours = false;
  String? _erreur;

  @override
  void dispose() {
    _nomController.dispose();
    _prenomController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _soumettre() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _enCours = true;
      _erreur = null;
    });

    final email = _emailController.text.trim().toLowerCase();
    try {
      if (_creationCompte) {
        await widget.authService.creerCompte(
          nom: _nomController.text.trim(),
          prenom: _prenomController.text.trim(),
          email: email,
          motDePasse: _passwordController.text,
        );
      } else {
        await widget.authService.connecter(
          email: email,
          motDePasse: _passwordController.text,
        );
      }
      if (mounted) widget.onAuthenticated(email);
    } on StateError catch (error) {
      if (mounted) setState(() => _erreur = error.message);
    } catch (error) {
      if (mounted) {
        setState(() => _erreur = 'Impossible d’enregistrer le compte : $error');
      }
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      Icons.medical_services_outlined,
                      size: 64,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Assistant Médical',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _creationCompte
                          ? 'Créez un compte local pour continuer.'
                          : 'Connectez-vous pour accéder à l’application.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 28),
                    if (_creationCompte) ...[
                      TextFormField(
                        controller: _nomController,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Nom',
                          prefixIcon: Icon(Icons.person_outline),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if ((value ?? '').trim().isEmpty) {
                            return 'Saisissez votre nom.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _prenomController,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Prénom',
                          prefixIcon: Icon(Icons.person_outline),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if ((value ?? '').trim().isEmpty) {
                            return 'Saisissez votre prénom.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                    ],
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autocorrect: false,
                      decoration: const InputDecoration(
                        labelText: 'Adresse e-mail',
                        prefixIcon: Icon(Icons.email_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final email = value?.trim() ?? '';
                        if (!email.contains('@') || !email.contains('.')) {
                          return 'Saisissez une adresse e-mail valide.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: !_motDePasseVisible,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _soumettre(),
                      decoration: InputDecoration(
                        labelText: 'Mot de passe',
                        prefixIcon: const Icon(Icons.lock_outline),
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          onPressed: () => setState(
                            () => _motDePasseVisible = !_motDePasseVisible,
                          ),
                          icon: Icon(
                            _motDePasseVisible
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if ((value ?? '').length < 8) {
                          return 'Le mot de passe doit contenir au moins 8 caractères.';
                        }
                        return null;
                      },
                    ),
                    if (_erreur != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _erreur!,
                        style: TextStyle(color: theme.colorScheme.error),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _enCours ? null : _soumettre,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: _enCours
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                _creationCompte
                                    ? 'Créer mon compte'
                                    : 'Se connecter',
                              ),
                      ),
                    ),
                    TextButton(
                      onPressed: _enCours
                          ? null
                          : () => setState(() {
                              _creationCompte = !_creationCompte;
                              _erreur = null;
                            }),
                      child: Text(
                        _creationCompte
                            ? 'J’ai déjà un compte : connexion'
                            : 'Pas encore de compte ? Créer un compte',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Compte stocké uniquement sur cet appareil. Cette connexion locale '
                      'ne remplace pas une authentification serveur.',
                      style: theme.textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
