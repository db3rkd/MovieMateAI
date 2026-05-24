import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:vibemon/screens/login_screen.dart';

// Localization Imports
import 'package:vibemon/l10n/app_localizations.dart';
import 'package:vibemon/services/language_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // App Colors
  final Color _bgColor = const Color(0xFF050505);
  final Color _cardColor = const Color(0xFF1C1C1C);
  final Color _accentColor = const Color(0xFF00FFC2); // Neon Teal

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Text(
                AppLocalizations.of(context)!.settings,
                style: GoogleFonts.poppins(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 32),

              // General Settings Section
              Text(
                AppLocalizations.of(context)!.general,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.white54,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 16),

              // Language Tile
              ListenableBuilder(
                listenable: LanguageService.instance,
                builder: (context, child) {
                  return _buildSettingsTile(
                    icon: Icons.language,
                    title: AppLocalizations.of(context)!.language,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _getLanguageName(
                            LanguageService.instance.locale.languageCode,
                          ),
                          style: GoogleFonts.poppins(
                            color: Colors.white54,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.arrow_forward_ios_rounded,
                          color: Colors.white24,
                          size: 16,
                        ),
                      ],
                    ),
                    onTap: () {
                      _showLanguageSelector(context);
                    },
                  );
                },
              ),
              const SizedBox(height: 16),

              // Privacy Policy Tile
              _buildSettingsTile(
                icon: Icons.lock_outline_rounded,
                title: AppLocalizations.of(context)!.privacyPolicy,
                onTap: () {
                  print('Open Privacy Policy');
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Opening Privacy Policy...'),
                      backgroundColor: _cardColor,
                    ),
                  );
                },
              ),

              const SizedBox(height: 32),

              // Account Management Section
              Text(
                AppLocalizations.of(context)!.account,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.white54,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 16),

              // Log Out Tile
              _buildSettingsTile(
                icon: Icons.logout,
                title: AppLocalizations.of(context)!.logout,
                onTap: () async {
                  await Supabase.instance.client.auth.signOut();
                  if (mounted) {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(
                        builder: (context) => const LoginScreen(),
                      ),
                      (route) => false,
                    );
                  }
                },
              ),
              const SizedBox(height: 16),

              // Delete Account Tile (Danger Zone)
              _buildSettingsTile(
                icon: Icons.delete_forever,
                title: AppLocalizations.of(context)!.deleteAccount,
                iconColor: Colors.redAccent,
                textColor: Colors.redAccent,
                onTap: () => _showDeleteConfirmationDialog(),
              ),

              const Spacer(), // Pushes the User ID section to the bottom
              // User Identity Section
              _buildUserIdentitySection(),
              const SizedBox(height: 80), // Bottom padding for navbar
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    Widget? trailing,
    required VoidCallback onTap,
    Color? iconColor,
    Color? textColor,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.05)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: (iconColor ?? _accentColor).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor ?? _accentColor, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: textColor ?? Colors.white,
                  ),
                ),
              ),
              if (trailing != null) trailing,
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUserIdentitySection() {
    final user = Supabase.instance.client.auth.currentUser;
    final userId = user?.id ?? 'Not Signed In';
    final shortId = userId.length > 8 ? '${userId.substring(0, 8)}...' : userId;

    return Column(
      children: [
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.03),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withOpacity(0.05)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${AppLocalizations.of(context)!.userId}: ',
                style: GoogleFonts.poppins(color: Colors.white54, fontSize: 12),
              ),
              Text(
                shortId,
                style: GoogleFonts.spaceMono(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 24,
                width: 24,
                child: IconButton(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  icon: const Icon(Icons.copy_rounded, size: 14),
                  color: _accentColor,
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: userId));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Row(
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              color: _accentColor,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'User ID copied to clipboard!',
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        backgroundColor: const Color(0xFF2C2C2C),
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: _accentColor.withOpacity(0.3),
                          ),
                        ),
                        margin: const EdgeInsets.all(24),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'VibeMon v1.0.0',
          style: GoogleFonts.poppins(color: Colors.white24, fontSize: 10),
        ),
      ],
    );
  }

  Future<void> _showDeleteConfirmationDialog() async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false, // User must tap button!
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: _cardColor,
          title: Text(
            'Delete Account',
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: SingleChildScrollView(
            child: ListBody(
              children: <Widget>[
                Text(
                  'Your account will be permanently deleted. Are you sure?',
                  style: GoogleFonts.poppins(color: Colors.white70),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: Text(
                'Cancel',
                style: GoogleFonts.poppins(
                  color: Colors.grey,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: Text(
                'Delete',
                style: GoogleFonts.poppins(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
              onPressed: () async {
                // Close the dialog first to prevent user interactions
                Navigator.of(context).pop();

                try {
                  final userId = Supabase.instance.client.auth.currentUser?.id;
                  if (userId == null) {
                    throw Exception("User not found");
                  }

                  // 1. Delete Activity (Wait for it)
                  await Supabase.instance.client
                      .from('user_activity')
                      .delete()
                      .eq('user_id', userId);

                  // 2. Delete Saved Items (Wait for it)
                  await Supabase.instance.client
                      .from('saved_items')
                      .delete()
                      .eq('user_id', userId);

                  // 3. Delete Profile (Wait for it)
                  await Supabase.instance.client
                      .from('profiles')
                      .delete()
                      .eq('id', userId);

                  // 4. Success Message
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Account data deleted.',
                          style: GoogleFonts.poppins(color: Colors.white),
                        ),
                        backgroundColor: _accentColor,
                      ),
                    );
                  }
                } catch (e) {
                  // Log error but allow logout to proceed so user isn't stuck
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Error deleting some data, but logging out...',
                          style: GoogleFonts.poppins(color: Colors.white),
                        ),
                        backgroundColor: Colors.orangeAccent,
                      ),
                    );
                  }
                } finally {
                  // 5. Force Logout and Redirect
                  await Supabase.instance.client.auth.signOut();
                  if (mounted) {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(
                        builder: (context) => const LoginScreen(),
                      ),
                      (route) => false,
                    );
                  }
                }
              },
            ),
          ],
        );
      },
    );
  }

  String _getLanguageName(String code) {
    switch (code) {
      case 'en':
        return 'English';
      case 'tr':
        return 'Türkçe';
      case 'ko':
        return '한국어';
      case 'ja':
        return '日本語';
      case 'pt':
        return 'Português';
      case 'zh':
        return '中文';
      case 'es':
        return 'Español';
      case 'fr':
        return 'Français';
      case 'it':
        return 'Italiano';
      case 'de':
        return 'Deutsch';
      case 'hi':
        return 'हिन्दी';
      default:
        return 'English';
    }
  }

  void _showLanguageSelector(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1C1C1C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                AppLocalizations.of(context)!.language,
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: LanguageService.instance.supportedLanguages.length,
                  itemBuilder: (context, index) {
                    final code =
                        LanguageService.instance.supportedLanguages[index];
                    final isSelected =
                        LanguageService.instance.locale.languageCode == code;

                    return ListTile(
                      title: Text(
                        _getLanguageName(code),
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          color: isSelected ? _accentColor : Colors.white70,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                      onTap: () {
                        // Update language
                        LanguageService.instance.changeLanguage(Locale(code));
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _accentColor,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: Text(
                      AppLocalizations.of(context)!.save,
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
