import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user.dart';

class AuthService {
  final SupabaseClient _client;

  AuthService(this._client);

  Future<AppUser> register(String name, String email, String password) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {'name': name},
    );

    final user = response.user;
    if (user == null) {
      throw Exception('Errore durante la registrazione');
    }

    if (response.session == null) {
      // Email confirmation required
      throw Exception('Controlla la tua email per confermare la registrazione');
    }

    // Try to create profile
    try {
      await _client.from('profiles').insert({
        'id': user.id,
        'name': name,
        'is_guest': false,
      });
    } catch (e) {
      // Profile might already exist from trigger
    }

    return AppUser(
      id: user.id,
      name: name,
      email: email.toLowerCase(),
      createdAt: user.createdAt,
      isGuest: false,
    );
  }

  Future<AppUser> login(String email, String password) async {
    final response = await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );

    final user = response.user;
    if (user == null) {
      throw Exception('Email o password non corretti');
    }

    String userName = 'Utente';
    try {
      final profile = await _client
          .from('profiles')
          .select('name')
          .eq('id', user.id)
          .single();
      userName = profile['name'] ?? 'Utente';
    } catch (_) {}

    return AppUser(
      id: user.id,
      name: userName,
      email: user.email?.toLowerCase() ?? '',
      createdAt: user.createdAt,
      isGuest: false,
    );
  }

  Future<void> logout() async {
    await _client.auth.signOut();
  }

  Future<AppUser?> getCurrentUser() async {
    final response = await _client.auth.getUser();
    final user = response.user;
    if (user == null) return null;

    String userName = 'Utente';
    bool isGuest = false;
    try {
      final profile = await _client
          .from('profiles')
          .select('name, is_guest')
          .eq('id', user.id)
          .single();
      userName = profile['name'] ?? 'Utente';
      isGuest = profile['is_guest'] ?? false;
    } catch (_) {}

    return AppUser(
      id: user.id,
      name: userName,
      email: user.email?.toLowerCase() ?? '',
      createdAt: user.createdAt,
      isGuest: isGuest,
    );
  }

  Future<bool> isLoggedIn() async {
    final user = await getCurrentUser();
    return user != null;
  }

  Future<AppUser> loginAsGuest() async {
    final response = await _client.auth.signInAnonymously();
    final user = response.user;
    if (user == null) {
      throw Exception("Errore durante l'accesso come ospite");
    }

    try {
      await _client.from('profiles').insert({
        'id': user.id,
        'name': 'Ospite',
        'is_guest': true,
      });
    } catch (e) {
      // Profile might already exist
    }

    return AppUser(
      id: user.id,
      name: 'Ospite',
      email: 'guest@local',
      createdAt: user.createdAt,
      isGuest: true,
    );
  }
}
