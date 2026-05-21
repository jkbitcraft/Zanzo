import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../features/auth/data/auth_service.dart';
import '../../shared/settings/app_settings.dart';
import '../../shared/errors/user_facing_error.dart';
import '../auth/sign_in_sheet.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  /// 6 distinct pin colors — picked from Material's 600 weight and
  /// spaced evenly around the colour wheel so no two read as variants
  /// of the same hue. Fits on a single row on a standard-width phone.
  static const _pinColors = <Color>[
    Color(0xFFE53935), // red
    Color(0xFFFB8C00), // orange (true orange, not red-orange)
    Color(0xFF43A047), // green
    Color(0xFF00897B), // teal
    Color(0xFF1E88E5), // blue
    Color(0xFF8E24AA), // purple
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _SectionHeader(label: 'Appearance'),
          _SettingsCard(
            children: [
              ValueListenableBuilder(
                valueListenable: AppSettingsController.instance.settings,
                builder: (context, settings, _) {
                  return ListTile(
                    leading: const Icon(Icons.brightness_6_outlined),
                    title: const Text('Theme'),
                    subtitle: Text(
                      switch (settings.themeMode) {
                        ThemeMode.system => 'Match system',
                        ThemeMode.light => 'Light',
                        ThemeMode.dark => 'Dark',
                      },
                    ),
                    trailing: DropdownButton<ThemeMode>(
                      value: settings.themeMode,
                      underline: const SizedBox.shrink(),
                      onChanged: (mode) {
                        if (mode == null) return;
                        AppSettingsController.instance.setThemeMode(mode);
                      },
                      items: const [
                        DropdownMenuItem(
                          value: ThemeMode.system,
                          child: Text('System'),
                        ),
                        DropdownMenuItem(
                          value: ThemeMode.light,
                          child: Text('Light'),
                        ),
                        DropdownMenuItem(
                          value: ThemeMode.dark,
                          child: Text('Dark'),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          _SettingsCard(
            children: [
              ValueListenableBuilder(
                valueListenable: AppSettingsController.instance.settings,
                builder: (context, settings, _) {
                  return ListTile(
                    leading: const Icon(Icons.map_outlined),
                    title: const Text('Map'),
                    subtitle: Text(
                      switch (settings.mapStyle) {
                        MapStylePreference.followAppTheme =>
                          'Match app theme',
                        MapStylePreference.light => 'Light',
                        MapStylePreference.dark => 'Dark',
                      },
                    ),
                    trailing: DropdownButton<MapStylePreference>(
                      value: settings.mapStyle,
                      underline: const SizedBox.shrink(),
                      onChanged: (style) {
                        if (style == null) return;
                        AppSettingsController.instance.setMapStyle(style);
                      },
                      items: const [
                        DropdownMenuItem(
                          value: MapStylePreference.followAppTheme,
                          child: Text('Match app theme'),
                        ),
                        DropdownMenuItem(
                          value: MapStylePreference.light,
                          child: Text('Light'),
                        ),
                        DropdownMenuItem(
                          value: MapStylePreference.dark,
                          child: Text('Dark'),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          _SettingsCard(
            children: [
              ValueListenableBuilder(
                valueListenable: AppSettingsController.instance.settings,
                builder: (context, settings, _) {
                  return ListTile(
                    leading: const Icon(Icons.color_lens_outlined),
                    title: const Text('Note pin color'),
                    subtitle: const Text('How your pins appear on the map'),
                    trailing: CircleAvatar(
                      radius: 12,
                      backgroundColor: settings.pinColor,
                    ),
                  );
                },
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: ValueListenableBuilder(
                  valueListenable: AppSettingsController.instance.settings,
                  builder: (context, settings, _) {
                    final selectedArgb = settings.pinColorValue;
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: _pinColors.map((c) {
                        final selected = selectedArgb == c.toARGB32();
                        return _PinSwatch(
                          color: c,
                          selected: selected,
                          onTap: () =>
                              AppSettingsController.instance.setPinColor(c),
                        );
                      }).toList(growable: false),
                    );
                  },
                ),
              ),
              const Divider(height: 1),
              ValueListenableBuilder(
                valueListenable: AppSettingsController.instance.settings,
                builder: (context, settings, _) {
                  return ListTile(
                    leading: Icon(settings.pinIcon),
                    title: const Text('Pin icon'),
                    subtitle: const Text(
                      'The glyph used for every pin on the map',
                    ),
                  );
                },
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: ValueListenableBuilder(
                  valueListenable: AppSettingsController.instance.settings,
                  builder: (context, settings, _) {
                    final currentIndex = settings.pinIconIndex;
                    final pinColor = settings.pinColor;
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List<Widget>.generate(
                        kPinIconChoices.length,
                        (i) => _IconSwatch(
                          icon: kPinIconChoices[i],
                          color: pinColor,
                          selected: i == currentIndex,
                          onTap: () =>
                              AppSettingsController.instance.setPinIcon(i),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SectionHeader(label: 'Account'),
          _SettingsCard(
            children: [
              StreamBuilder(
                stream: FirebaseAuth.instance.authStateChanges(),
                builder: (context, snapshot) {
                  final user = snapshot.data;
                  if (user == null) {
                    return ListTile(
                      leading: const Icon(Icons.login),
                      title: const Text('Sign in'),
                      subtitle: const Text(
                        'Required to drop notes. Browsing stays anonymous.',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        showModalBottomSheet<bool>(
                          context: context,
                          isScrollControlled: true,
                          showDragHandle: true,
                          builder: (_) => const SignInSheet(),
                        );
                      },
                    );
                  }
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!user.emailVerified)
                        ListTile(
                          leading: Icon(
                            Icons.mark_email_unread_outlined,
                            color: theme.colorScheme.primary,
                          ),
                          title: const Text('Verify your email'),
                          subtitle: const Text(
                            'Tap to resend the confirmation link',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _resendEmailVerification(context),
                        ),
                      ListTile(
                        leading: CircleAvatar(
                          backgroundColor: theme.colorScheme.primaryContainer,
                          child: Text(
                            (user.email ?? 'Z').substring(0, 1).toUpperCase(),
                            style: TextStyle(
                              color: theme.colorScheme.onPrimaryContainer,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        title: Text(user.email ?? 'Signed in'),
                        subtitle: Text(
                          user.emailVerified
                              ? 'Tap to sign out'
                              : 'Email not verified yet · tap to sign out',
                        ),
                        trailing: const Icon(Icons.logout),
                        onTap: () => _confirmSignOut(context),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SectionHeader(label: 'About'),
          _SettingsCard(
            children: [
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('Zanzo'),
                subtitle: const Text(
                  'Anonymous notes, pinned to real places. Notes expire after 7 days.',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static Future<void> _resendEmailVerification(BuildContext context) async {
    try {
      await AuthService(FirebaseAuth.instance).sendEmailVerification();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Verification email sent. Check your inbox.'),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(userFacingErrorMessage(e))),
      );
    }
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'You can still browse notes anonymously, but you will need to sign in again to post.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    if (!context.mounted) return;

    try {
      await AuthService(FirebaseAuth.instance).signOut();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Signed out.')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(userFacingErrorMessage(e))),
      );
    }
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
      child: Text(
        label.toUpperCase(),
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.primary,
          letterSpacing: 1.2,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(children: children),
    );
  }
}

class _PinSwatch extends StatelessWidget {
  const _PinSwatch({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected
                ? Theme.of(context).colorScheme.onSurface
                : Colors.transparent,
            width: 2.5,
          ),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.35),
              blurRadius: selected ? 10 : 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: selected
            ? const Icon(Icons.check, size: 20, color: Colors.white)
            : null,
      ),
    );
  }
}

class _IconSwatch extends StatelessWidget {
  const _IconSwatch({
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? scheme.onSurface : Colors.transparent,
            width: 2.5,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.35),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Icon(icon, size: 22, color: color),
      ),
    );
  }
}
