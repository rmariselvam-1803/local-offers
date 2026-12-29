import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../account_settings.dart';
import '../post_actions.dart';
import '../subscription.dart';
import '../widgets/account_nav_bar.dart';
import 'welcome_screen.dart';
import '../auth/auth_session.dart';
import '../push/push_controls.dart';
import '../posts/post_repository.dart';

Future<void> openAccountSettings(BuildContext context, AccountKind account) =>
    Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => SettingsScreen(account: account)));

Future<void> openAccountDetails(BuildContext context, AccountKind account) =>
    Navigator.of(context).push<void>(MaterialPageRoute(
        builder: (_) => _DetailsScreen(settings: settingsFor(account))));

const _red = Color(0xFFFF3B4A);

ThemeData _settingsTheme() => ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: 'Poppins',
      colorScheme: ColorScheme.fromSeed(seedColor: _red),
      scaffoldBackgroundColor: const Color(0xFFF7F8FB),
      appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white, foregroundColor: Color(0xFF1A1A1A)),
      inputDecorationTheme:
          const InputDecorationTheme(border: OutlineInputBorder()),
    );

class _Page extends StatelessWidget {
  const _Page({required this.title, required this.children});
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Theme(
        data: _settingsTheme(),
        child: Scaffold(
          appBar: AppBar(title: Text(title)),
          body: SafeArea(
              child: ListView(
                  padding: const EdgeInsets.all(16), children: children)),
        ),
      );
}

void _message(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

bool _save(BuildContext context, AccountSettings settings,
    Map<String, dynamic> changes) {
  try {
    settings.save(changes);
    return true;
  } catch (_) {
    _message(context, 'Could not save. Allow browser storage and try again.');
    return false;
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.account});
  final AccountKind account;

  void _open(BuildContext context, Widget child) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => child));

  Future<void> _leave(BuildContext context, {bool delete = false}) async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => Theme(
          data: _settingsTheme(),
          child: AlertDialog(
            title: Text(delete ? 'Delete Account?' : 'Logout?'),
            content: Text(delete
                ? 'This app currently stores account settings on this browser only. Delete this account’s local details, preferences and session? This cannot be undone. No server account will be deleted.'
                : 'Return to the welcome screen? Your saved account settings will be kept.'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel')),
              FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(delete ? 'Delete local account' : 'Logout')),
            ],
          )),
    );
    if (accepted != true || !context.mounted) return;
    try {
      await signOutGoogle();
    } catch (_) {
      if (context.mounted) {
        _message(context,
            'Could not sign out. Check your connection and try again.');
      }
      return;
    }
    if (!context.mounted) return;
    if (delete) {
      try {
        settingsFor(account).delete();
      } catch (_) {
        _message(context, 'Could not delete local data. Please try again.');
        return;
      }
    }
    if (account == AccountKind.customer) {
      CustomerSubscription.active.value = false;
      AlfaPostActions.liked.value = false;
      AlfaPostActions.saved.value = false;
      AlfaPostActions.likes.value = 124;
      AlfaPostActions.commentCount.value = 18;
      AlfaPostActions.shares.value = 12;
      AlfaPostActions.comments.value = [];
    } else {
      ShopSubscription.active.value = false;
      OwnerPostActions.liked.value = false;
      OwnerPostActions.saved.value = false;
      OwnerPostActions.likes.value = 256;
      OwnerPostActions.commentCount.value = 32;
      OwnerPostActions.shares.value = 45;
      OwnerPostActions.comments.value = [];
    }
    if (context.mounted) {
      clearAuthProfile();
      Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute<void>(builder: (_) => const WelcomeScreen()),
          (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = settingsFor(account);
    return _Page(title: 'Settings', children: [
      Text(
          account == AccountKind.customer
              ? 'Customer Account'
              : 'Shop Owner Account',
          style: const TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      Card(
          clipBehavior: Clip.antiAlias,
          child: Column(children: [
            _Row(
                Icons.person_outline,
                'Account Details',
                'Edit name, mobile number and email',
                () => openAccountDetails(context, account)),
            _Row(
                Icons.location_on_outlined,
                'Location Settings',
                'Change your city and area',
                () => _open(context,
                    _DetailsScreen(settings: settings, location: true))),
            _Row(
                Icons.notifications_none,
                'Notifications',
                'New offers, favourite shops updates',
                () => _open(context, _PreferencesScreen(settings: settings))),
            _Row(
                Icons.shield_outlined,
                'Privacy & Security',
                'Privacy options, account security',
                () => _open(context,
                    _PreferencesScreen(settings: settings, privacy: true))),
            _Row(
                Icons.headset_mic_outlined,
                'Help & Support',
                'Contact support, report a problem',
                () => _open(context, _HelpScreen(settings: settings))),
            _Row(
                Icons.description_outlined,
                'About & Legal',
                'About app, Terms, Privacy Policy',
                () => _open(context, const _LegalScreen())),
            _Row(
                Icons.delete_outline,
                'Delete Account',
                'Delete account data saved on this browser',
                () => _leave(context, delete: true),
                destructive: true),
            _Row(Icons.logout, 'Logout', '', () => _leave(context),
                destructive: true),
          ])),
    ]);
  }
}

class _Row extends StatelessWidget {
  const _Row(this.icon, this.title, this.subtitle, this.onTap,
      {this.destructive = false});
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  final bool destructive;
  @override
  Widget build(BuildContext context) => Column(children: [
        ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading:
              Icon(icon, color: destructive ? _red : const Color(0xFF697C91)),
          title: Text(title,
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: destructive ? _red : null)),
          subtitle: subtitle.isEmpty ? null : Text(subtitle),
          trailing: const Icon(Icons.chevron_right, size: 20),
          onTap: onTap,
        ),
        const Divider(height: 1, indent: 16, endIndent: 16),
      ]);
}

class _DetailsScreen extends StatefulWidget {
  const _DetailsScreen({required this.settings, this.location = false});
  final AccountSettings settings;
  final bool location;
  @override
  State<_DetailsScreen> createState() => _DetailsScreenState();
}

class _DetailsScreenState extends State<_DetailsScreen> {
  bool _uploadingPhoto = false;

  Future<void> _changePhoto() async {
    setState(() => _uploadingPhoto = true);
    var photos = <String>[];
    try {
      photos = await choosePostPhotos(1);
      if (!mounted || photos.isEmpty) return;
      await uploadCustomerPhoto(photos.single);
      if (mounted) _message(context, 'Profile photo updated');
    } catch (_) {
      if (mounted) _message(context, 'Could not save photo. Try again.');
    } finally {
      releasePostPhotos(photos);
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.settings.name);
  late final _phone = TextEditingController(text: widget.settings.phone);
  late final _email = TextEditingController(text: widget.settings.email);
  late final _city = TextEditingController(text: widget.settings.city);
  late final _area = TextEditingController(text: widget.settings.area);
  @override
  void dispose() {
    for (final c in [_name, _phone, _email, _city, _area]) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _field(String label, TextEditingController controller,
          {TextInputType? keyboard, String? Function(String?)? validator}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: TextFormField(
            controller: controller,
            keyboardType: keyboard,
            decoration: InputDecoration(labelText: label),
            validator: validator ??
                (value) => value == null || value.trim().isEmpty
                    ? 'Enter $label'
                    : null),
      );
  @override
  Widget build(BuildContext context) => _Page(
          title: widget.location ? 'Location Settings' : 'Account Details',
          children: [
            const Text('Changes are saved on this browser for this account.'),
            if (!widget.location &&
                widget.settings.account == AccountKind.customer)
              OutlinedButton.icon(
                onPressed: _uploadingPhoto ? null : _changePhoto,
                icon: const Icon(Icons.add_a_photo_outlined),
                label: Text(
                    _uploadingPhoto ? 'Uploading…' : 'Upload profile photo'),
              ),
            const SizedBox(height: 20),
            Form(
                key: _form,
                child: Column(children: [
                  if (widget.location) ...[
                    _field('City', _city),
                    _field('Area', _area),
                  ] else ...[
                    _field('Name', _name),
                    _field('Mobile number', _phone,
                        keyboard: TextInputType.phone, validator: (value) {
                      final digits =
                          (value ?? '').replaceAll(RegExp(r'\D'), '');
                      return RegExp(r'^[6-9]\d{9}$').hasMatch(digits) ||
                              RegExp(r'^91[6-9]\d{9}$').hasMatch(digits)
                          ? null
                          : 'Enter a valid Indian mobile number';
                    }),
                    _field('Email / Gmail', _email,
                        keyboard: TextInputType.emailAddress,
                        validator: (value) =>
                            RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                    .hasMatch((value ?? '').trim())
                                ? null
                                : 'Enter a valid email address'),
                  ],
                  SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () {
                          if (!_form.currentState!.validate()) return;
                          final changes = widget.location
                              ? {
                                  'city': _city.text.trim(),
                                  'area': _area.text.trim()
                                }
                              : {
                                  'name': _name.text.trim(),
                                  'phone': _phone.text.trim(),
                                  'email': _email.text.trim()
                                };
                          if (_save(context, widget.settings, changes)) {
                            _message(context, 'Changes saved');
                            Navigator.pop(context);
                          }
                        },
                        child: const Text('Save Changes'),
                      )),
                ])),
          ]);
}

class _PreferencesScreen extends StatelessWidget {
  const _PreferencesScreen({required this.settings, this.privacy = false});
  final AccountSettings settings;
  final bool privacy;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: settings,
      builder: (context, _) => _Page(
            title: privacy ? 'Privacy & Security' : 'Notifications',
            children: [
              Text(privacy
                  ? 'These preferences are saved for this browser. Google sign-in sessions are managed securely by the server.'
                  : 'Manage browser notifications on this device.'),
              const SizedBox(height: 16),
              if (privacy) ...[
                _toggle(context, 'showPhone', 'Show mobile number',
                    'Allow your number on a future public profile',
                    fallback: false),
                _toggle(context, 'showEmail', 'Show email address',
                    'Allow your email on a future public profile',
                    fallback: false),
                _toggle(context, 'personalised', 'Personalised offers',
                    'Remember your preference for relevant offers'),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                    icon: const Icon(Icons.shield_outlined),
                    label: const Text('Account security'),
                    onPressed: () => showDialog<void>(
                        context: context,
                        builder: (context) => AlertDialog(
                              title: const Text('Account security'),
                              content: const Text(
                                  'Google Sign-In is verified by the server. Manage your Google password and security in your Google Account. Mobile accounts require their saved password. Passwords are stored as secure hashes. Use Logout here to end this app session. Mobile numbers are not OTP-verified.'),
                              actions: [
                                TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('Close'))
                              ],
                            ))),
              ] else ...[
                const PushControls(),
              ],
            ],
          ));
  Widget _toggle(
          BuildContext context, String key, String title, String subtitle,
          {bool fallback = true}) =>
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(title),
        subtitle: Text(subtitle),
        value: settings.enabled(key, fallback: fallback),
        onChanged: (value) => _save(context, settings, {key: value}),
      );
}

class _HelpScreen extends StatefulWidget {
  const _HelpScreen({required this.settings});
  final AccountSettings settings;
  @override
  State<_HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<_HelpScreen> {
  final _form = GlobalKey<FormState>();
  late final _report = TextEditingController(text: widget.settings.report);
  @override
  void dispose() {
    _report.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _Page(title: 'Help & Support', children: [
        const ExpansionTile(
            title: Text('How do I install the app?'),
            children: [
              Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                      'Open Local Offers in your browser. Use Install app or Add to Home Screen when your browser offers it.'))
            ]),
        const ExpansionTile(
            title: Text('Where are my changes saved?'),
            children: [
              Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                      'Account settings are stored in this browser, separately for customer and shop owner. They are not synced to other devices.'))
            ]),
        const SizedBox(height: 20),
        const Text('Report a problem',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        const Text(
            'Support delivery is not connected yet. Save a draft here, or copy it to send to your support contact.'),
        const SizedBox(height: 16),
        Form(
            key: _form,
            child: TextFormField(
                controller: _report,
                maxLines: 5,
                decoration:
                    const InputDecoration(labelText: 'Describe the problem'),
                validator: (value) => (value ?? '').trim().length < 10
                    ? 'Describe the problem in at least 10 characters'
                    : null)),
        const SizedBox(height: 12),
        FilledButton(
            onPressed: () {
              if (_form.currentState!.validate() &&
                  _save(context, widget.settings,
                      {'report': _report.text.trim()})) {
                _message(context, 'Draft saved on this browser');
              }
            },
            child: const Text('Save report draft')),
        OutlinedButton.icon(
            icon: const Icon(Icons.copy),
            label: const Text('Copy support message'),
            onPressed: () async {
              if (!_form.currentState!.validate()) return;
              try {
                await Clipboard.setData(ClipboardData(
                    text:
                        'Local Offers · ${widget.settings.account.name}\n${_report.text.trim()}'));
                if (context.mounted) {
                  _message(context, 'Support message copied');
                }
              } catch (_) {
                if (context.mounted) {
                  _message(context,
                      'Copy unavailable. Select and copy your report text.');
                }
              }
            }),
      ]);
}

class _LegalScreen extends StatelessWidget {
  const _LegalScreen();
  @override
  Widget build(BuildContext context) =>
      const _Page(title: 'About & Legal', children: [
        Text('Local Offer Shop',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        Text('Version 1.0.0 · Discover · Save · Shop Local'),
        SizedBox(height: 20),
        ExpansionTile(title: Text('About app'), children: [
          Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                  'Discover local shops and offers, save your favourites, and manage shop posts. This build includes demonstration data.'))
        ]),
        ExpansionTile(title: Text('Terms of Service'), children: [
          Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                  'Published Terms of Service have not been provided yet. Offer availability and prices should be confirmed directly with the shop. This information is a build notice, not a published legal agreement.'))
        ]),
        ExpansionTile(title: Text('Privacy Policy'), children: [
          Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                  'Published Privacy Policy has not been provided yet. Google sign-in stores your basic identity and app session on the server. Profile preferences and support drafts stay in this browser. Deleting the local account clears those local settings and signs out; it does not delete the server identity.'))
        ]),
      ]);
}
