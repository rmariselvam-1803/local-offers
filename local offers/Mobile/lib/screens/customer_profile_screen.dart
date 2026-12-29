import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../subscription.dart';
import '../account_settings.dart';
import 'settings_screen.dart';
import '../widgets/account_nav_bar.dart';
import 'customer_subscription_screen.dart';
import '../posts/post_repository.dart';
import '../widgets/home_post_feed.dart';
import '../widgets/post_photo.dart';
import 'search_offers_screen.dart';

void openCustomerProfile(BuildContext context) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const CustomerProfileScreen()),
  );
}

class CustomerProfileScreen extends StatefulWidget {
  const CustomerProfileScreen({super.key});

  @override
  State<CustomerProfileScreen> createState() => _CustomerProfileScreenState();
}

class _CustomerProfileScreenState extends State<CustomerProfileScreen> {
  String get _name => customerSettings.name;
  String get _phone => customerSettings.phone;
  String get _email => customerSettings.email;
  int _section = 0;
  static const _keys = ['liked', 'shops', 'saved', 'viewed'];
  Map<String, dynamic> _profile = {};
  bool _loading = true;
  bool _failed = false;
  int _request = 0;

  List<Map<String, dynamic>> _items(int section) =>
      (_profile[_keys[section]] as List? ?? []).cast<Map<String, dynamic>>();

  Future<void> _loadProfile() async {
    final request = ++_request;
    try {
      final profile = await fetchCustomerProfile();
      if (!mounted || request != _request) return;
      setState(() {
        _profile = profile;
        _loading = false;
        _failed = false;
      });
    } catch (_) {
      if (!mounted || request != _request) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  static const _sections = [
    'Liked Offers',
    'Saved Shops',
    'My Offers',
    'Recently Viewed'
  ];

  @override
  void initState() {
    super.initState();
    customerSettings.addListener(_refreshSettings);
    customerProfileVersion.addListener(_loadProfile);
    _loadProfile();
  }

  void _refreshSettings() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    customerSettings.removeListener(_refreshSettings);
    customerProfileVersion.removeListener(_loadProfile);
    super.dispose();
  }

  Future<void> _editProfile() =>
      openAccountDetails(context, AccountKind.customer);

  Widget _activityImage(Map<String, dynamic> item) {
    final image = _section == 1
        ? item['avatarUrl'] as String?
        : (item['images'] as List).firstOrNull as String?;
    return image == null
        ? const Icon(Icons.storefront_outlined)
        : ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: PostPhoto(image, width: 42, height: 42));
  }

  void _openSettings() => openAccountSettings(context, AccountKind.customer);
  @override
  Widget build(BuildContext context) {
    const empty = [
      'No liked offers yet.',
      'No saved shops yet.',
      'No saved offers yet.',
      'No recently viewed offers yet.'
    ];
    final items = _items(_section);
    final photo = _profile['photoUrl'] as String?;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: const Color(0xFFF7F8FB),
        body: Column(
          children: [
            Expanded(
              child: SafeArea(
                bottom: false,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Profile',
                                  style: TextStyle(
                                      fontSize: 30,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF1A1A1A),
                                      height: 1.05)),
                              SizedBox(height: 2),
                              Text('Manage your account and saved offers',
                                  style: TextStyle(
                                      color: Color(0xFF9AA0A8), fontSize: 13)),
                            ],
                          ),
                        ),
                        Material(
                          color: const Color(0xFFF1F2F6),
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: _openSettings,
                            child: const SizedBox(
                                width: 36,
                                height: 36,
                                child: Icon(Icons.settings_outlined,
                                    size: 20, color: Color(0xFF3A3A3A))),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        GestureDetector(
                          onTap: _editProfile,
                          child: SizedBox(
                            width: 64,
                            height: 64,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                CircleAvatar(
                                  radius: 30,
                                  foregroundImage: photo == null
                                      ? null
                                      : PostPhoto.providerFor(photo),
                                  onForegroundImageError:
                                      photo == null ? null : (_, __) {},
                                  child: const Icon(Icons.person_outline),
                                ),
                                const Positioned(
                                  right: 0,
                                  bottom: 0,
                                  child: CircleAvatar(
                                    radius: 11,
                                    backgroundColor: Color(0xFF3A3A3A),
                                    child: Icon(Icons.photo_camera,
                                        size: 12, color: Colors.white),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_name,
                                  style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF1A1A1A))),
                              Text(_phone,
                                  style: const TextStyle(
                                      color: Color(0xFF1A1A1A),
                                      fontSize: 13,
                                      height: 1.3,
                                      fontWeight: FontWeight.w600)),
                              Text(_email,
                                  style: const TextStyle(
                                      color: Color(0xFF1A1A1A),
                                      fontSize: 13,
                                      height: 1.3,
                                      fontWeight: FontWeight.w600)),
                              Text(
                                  '${customerSettings.area}, ${customerSettings.city}',
                                  style: const TextStyle(
                                      color: Color(0xFF697C91), fontSize: 12)),
                            ],
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: _editProfile,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF1A1A1A),
                            side: const BorderSide(color: Color(0xFFE5E7EB)),
                            backgroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 10),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          label: const Text('Edit Profile',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 13)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const _PlanCard(),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _StatCard(
                            icon: Icons.favorite,
                            color: const Color(0xFFFF4B6A),
                            wash: const Color(0xFFFFE4EC),
                            label: 'Liked Offers',
                            value: '${_items(0).length}',
                            selected: _section == 0,
                            onTap: () => setState(() => _section = 0)),
                        const SizedBox(width: 8),
                        _StatCard(
                            icon: Icons.storefront,
                            color: const Color(0xFF3B82F6),
                            wash: const Color(0xFFE7F0FF),
                            label: 'Saved Shops',
                            value: '${_items(1).length}',
                            selected: _section == 1,
                            onTap: () => setState(() => _section = 1)),
                        const SizedBox(width: 8),
                        _StatCard(
                            icon: Icons.local_offer,
                            color: const Color(0xFFF5A524),
                            wash: const Color(0xFFFFF3D6),
                            label: 'My Offers',
                            value: '${_items(2).length}',
                            selected: _section == 2,
                            onTap: () => setState(() => _section = 2)),
                        const SizedBox(width: 8),
                        _StatCard(
                            icon: Icons.schedule,
                            color: const Color(0xFF22C55E),
                            wash: const Color(0xFFE5F8EC),
                            label: 'Recently\nViewed',
                            value: '${_items(3).length}',
                            selected: _section == 3,
                            onTap: () => setState(() => _section = 3)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(_sections[_section],
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1A1A1A))),
                    const SizedBox(height: 10),
                    if (_loading)
                      const Center(child: CircularProgressIndicator())
                    else if (_failed)
                      Center(
                          child: TextButton(
                              onPressed: _loadProfile,
                              child:
                                  const Text('Could not load activity. Retry')))
                    else if (items.isEmpty)
                      Padding(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: Center(
                              child: Text(empty[_section],
                                  style: const TextStyle(
                                      color: Color(0xFF50525F)))))
                    else
                      for (final item in items)
                        Card(
                          color: Colors.white,
                          child: ListTile(
                            leading: _activityImage(item),
                            title: Text(
                                (_section == 1 ? item['name'] : item['title'])
                                    as String,
                                style:
                                    const TextStyle(color: Color(0xFF1A1A1A))),
                            subtitle: Text(
                                (_section == 1 ? item['area'] : item['shop'])
                                    as String,
                                style:
                                    const TextStyle(color: Color(0xFF50525F))),
                            trailing: const Icon(Icons.chevron_right,
                                color: Color(0xFF50525F)),
                            onTap: () {
                              if (!ensureCustomerSubscribed(context)) return;
                              if (_section == 1) {
                                openRegisteredShop(
                                    context, item['id'] as String);
                              } else {
                                openStoredPost(context, item);
                              }
                            },
                          ),
                        ),
                  ],
                ),
              ),
            ),
            AccountNavBar(
              account: AccountKind.customer,
              searchSelected: false,
              profileSelected: true,
              onHome: () => popToHome(context, AccountKind.customer),
              onSearch: () =>
                  openSearchOffers(context, account: AccountKind.customer),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => openCustomerSubscription(context),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: const Color(0xFFFFF1F3),
            borderRadius: BorderRadius.circular(16)),
        child: ValueListenableBuilder<bool>(
          valueListenable: CustomerSubscription.active,
          builder: (context, active, _) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const DecoratedBox(
                      decoration: BoxDecoration(
                          color: Color(0xFFFF3B4A),
                          borderRadius: BorderRadius.all(Radius.circular(12))),
                      child: SizedBox(
                          width: 44,
                          height: 44,
                          child: Icon(Icons.workspace_premium,
                              color: Colors.white)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Current Plan',
                              style: TextStyle(
                                  color: Color(0xFF9AA0A8), fontSize: 12)),
                          Text(
                            active ? 'STANDARD PLAN' : 'FREE PLAN',
                            style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                                color: Color(0xFF1A1A1A)),
                          ),
                          Text(
                            active
                                ? 'Valid till 17 Nov 2026'
                                : 'Subscribe to use the app',
                            style: const TextStyle(
                                color: Color(0xFF1A1A1A),
                                fontSize: 12,
                                fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: active
                            ? const Color(0xFFDCFCE7)
                            : const Color(0xFFE5E7EB),
                        borderRadius:
                            const BorderRadius.all(Radius.circular(12)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        child: Text(
                          active ? 'Active' : 'Inactive',
                          style: TextStyle(
                            color: active
                                ? const Color(0xFF16A34A)
                                : const Color(0xFF6B7280),
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const _PlanLine('Access to local offers'),
                const _PlanLine('Save your favourite offers'),
                const _PlanLine('Follow shops and get notifications'),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PlanLine extends StatelessWidget {
  const _PlanLine(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: Color(0xFF22C55E), size: 16),
          const SizedBox(width: 6),
          Expanded(
              child: Text(text,
                  style:
                      const TextStyle(fontSize: 13, color: Color(0xFF3A3A3A)))),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.color,
    required this.wash,
    required this.label,
    required this.value,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final Color wash;
  final String label;
  final String value;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border:
                  Border.all(color: selected ? color : const Color(0xFFEDEDED)),
            ),
            child: Column(
              children: [
                DecoratedBox(
                  decoration:
                      BoxDecoration(color: wash, shape: BoxShape.circle),
                  child: SizedBox(
                    width: 28,
                    height: 28,
                    child: Icon(icon, color: color, size: 16),
                  ),
                ),
                const SizedBox(height: 4),
                Text(label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 10,
                        color: Color(0xFF1A1A1A),
                        height: 1.15,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(value,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: Color(0xFF1A1A1A))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
