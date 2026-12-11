import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme.dart';
import '../../../core/database/database_helper.dart';
import '../data/auth_repository.dart';
import '../domain/auth_models.dart';
import '../../shell/app_providers.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _loginEmail = TextEditingController(text: 'admin@pizzahouse.cd');
  final _loginPassword = TextEditingController(text: 'demo123');
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _restaurant = TextEditingController();
  final _address = TextEditingController();

  List<Map<String, Object?>> _restaurants = [];
  int? _restaurantId;
  bool _register = false;
  String _accountRole = UserRole.restaurant.name;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadRestaurants();
  }

  Future<void> _loadRestaurants() async {
    final db = await DatabaseHelper.instance.database;
    final restaurants = await db.query('restaurants', orderBy: 'name');
    if (!mounted) return;
    setState(() {
      _restaurants = restaurants;
      _restaurantId ??= restaurants.isEmpty
          ? null
          : restaurants.first['id'] as int;
    });
  }

  @override
  void dispose() {
    _loginEmail.dispose();
    _loginPassword.dispose();
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _restaurant.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final appState = context.read<AppState>();
    final router = GoRouter.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final repo = AuthRepository();
      final SessionUser user;
      if (!_register) {
        user = await repo.login(_loginEmail.text, _loginPassword.text);
      } else if (_accountRole == UserRole.restaurant.name) {
        user = await repo.registerRestaurant(
          restaurantName: _restaurant.text,
          address: _address.text,
          phone: _phone.text,
          name: _name.text,
          email: _email.text,
          password: _password.text,
        );
      } else if (_accountRole == UserRole.livreur.name) {
        final restaurantId = _restaurantId;
        if (restaurantId == null) {
          throw Exception('Aucun restaurant disponible.');
        }
        user = await repo.registerCourier(
          restaurantId: restaurantId,
          name: _name.text,
          email: _email.text,
          phone: _phone.text,
          password: _password.text,
        );
      } else {
        user = await repo.registerClient(
          name: _name.text,
          email: _email.text,
          phone: _phone.text,
          password: _password.text,
        );
      }

      await appState.refreshAll();
      if (!mounted) return;
      switch (user.userRole) {
        case UserRole.client:
          router.go('/client');
        case UserRole.livreur:
          router.go('/courier');
        case UserRole.restaurant:
          router.go('/dashboard');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    bool secret = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: controller,
      obscureText: secret,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final restaurantSignup = _accountRole == UserRole.restaurant.name;
    final courierSignup = _accountRole == UserRole.livreur.name;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF9F1), Color(0xFFF3E3D3)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 58,
                              height: 58,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    AppColors.primary,
                                    AppColors.primaryDark,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: const Icon(
                                Icons.local_pizza,
                                size: 32,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 14),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'PIZZERIA POS',
                                    style: TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                  SizedBox(height: 3),
                                  Text(
                                    'Votre restaurant, en toute simplicité',
                                    style: TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 26),
                        Text(
                          _register ? 'Créer un compte' : 'Connexion',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _register ? 'Rejoignez notre communauté gourmande.' : 'Ravi de vous revoir. Connectez-vous pour continuer.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 22),
                        if (!_register) ...[
                          _field('E-mail', _loginEmail),
                          _field('Mot de passe', _loginPassword, secret: true),
                        ] else ...[
                          DropdownButtonFormField<String>(
                            initialValue: _accountRole,
                            decoration: const InputDecoration(
                              labelText: 'Type de compte',
                              border: OutlineInputBorder(),
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'restaurant',
                                child: Text('Restaurant'),
                              ),
                              DropdownMenuItem(
                                value: 'client',
                                child: Text('Client'),
                              ),
                              DropdownMenuItem(
                                value: 'livreur',
                                child: Text('Livreur'),
                              ),
                            ],
                            onChanged: (role) {
                              if (role != null) {
                                setState(() => _accountRole = role);
                              }
                            },
                          ),
                          const SizedBox(height: 16),
                          _field('Nom complet', _name),
                          _field('E-mail', _email),
                          _field('Téléphone', _phone),
                          _field(
                            'Mot de passe (6 caractères minimum)',
                            _password,
                            secret: true,
                          ),
                          if (restaurantSignup) ...[
                            _field('Nom du restaurant', _restaurant),
                            _field('Adresse', _address),
                          ],
                          if (courierSignup)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: DropdownButtonFormField<int>(
                                initialValue: _restaurantId,
                                decoration: const InputDecoration(
                                  labelText: 'Restaurant',
                                  border: OutlineInputBorder(),
                                ),
                                items: _restaurants
                                    .map(
                                      (restaurant) => DropdownMenuItem(
                                        value: restaurant['id'] as int,
                                        child: Text(
                                          restaurant['name'] as String,
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (id) =>
                                    setState(() => _restaurantId = id),
                              ),
                            ),
                        ],
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: AppColors.danger.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Text(
                                  _error!,
                                  style: const TextStyle(
                                    color: AppColors.danger,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        FilledButton(
                          onPressed: _busy ? null : _submit,
                          child: Text(
                            _busy
                                ? 'Traitement…'
                                : _register
                                ? 'S’inscrire'
                                : 'Se connecter',
                          ),
                        ),
                        TextButton(
                          onPressed: () => setState(() {
                            _register = !_register;
                            _error = null;
                          }),
                          child: Text(
                            _register
                                ? 'J’ai déjà un compte'
                                : 'Créer un compte',
                          ),
                        ),
                        if (!_register)
                          Container(
                            margin: const EdgeInsets.only(top: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'Compte démo restaurant\nadmin@pizzahouse.cd  •  demo123',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
