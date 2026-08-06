import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../theme/colors.dart';
import '../providers/auth_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    final user = authState.user;

    final items = [
      {'icon': '🔔', 'title': 'Notifiche', 'subtitle': 'Promemoria pasti'},
      {'icon': '🛡', 'title': 'Privacy', 'subtitle': 'Gestisci i tuoi dati'},
      {'icon': '💻', 'title': 'AI Backend', 'subtitle': 'Gemini AI - configura nel file .env'},
      {'icon': 'ℹ️', 'title': 'Informazioni', 'subtitle': 'Macrox v0.1.0'},
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              const Text('Profilo',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.textPrimary, letterSpacing: -0.5)),
              const SizedBox(height: 24),

              // Avatar
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: AppColors.blue,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: const Center(child: Text('👤', style: TextStyle(fontSize: 36))),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      user?.name ?? 'Utente Macrox',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user?.isGuest == true
                          ? 'Modalità ospite - i dati sono salvati'
                          : (user?.email ?? 'Inizia il tuo percorso!'),
                      style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Menu items
              ...items.map((item) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10)],
                    ),
                    child: ListTile(
                      leading: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.blue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(child: Text(item['icon']!, style: const TextStyle(fontSize: 20))),
                      ),
                      title: Text(item['title']!,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                      subtitle: Text(item['subtitle']!,
                          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                      trailing: const Text('›', style: TextStyle(fontSize: 22, color: AppColors.textHint)),
                    ),
                  )),

              const SizedBox(height: 16),

              // Logout
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton(
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Logout'),
                        content: const Text('Sei sicuro di voler uscire?'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annulla')),
                          TextButton(
                            onPressed: () {
                              Navigator.pop(ctx);
                              ref.read(authStateProvider.notifier).logout();
                            },
                            child: const Text('Esci', style: TextStyle(color: AppColors.red)),
                          ),
                        ],
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: AppColors.red.withValues(alpha: 0.3)),
                    backgroundColor: AppColors.red.withValues(alpha: 0.1),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Esci', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.red)),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
