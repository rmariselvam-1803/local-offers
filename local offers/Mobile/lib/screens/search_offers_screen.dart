import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/account_nav_bar.dart';
import '../posts/post_repository.dart';
import 'customer_subscription_screen.dart';
import 'shop_results_screen.dart';

void openSearchOffers(BuildContext context, {AccountKind account = AccountKind.customer}) {
  if (account == AccountKind.customer && !ensureCustomerSubscribed(context)) return;
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      settings: const RouteSettings(name: 'search'),
      builder: (_) => SearchOffersScreen(account: account),
    ),
  );
}

class SearchOffersScreen extends StatefulWidget {
  const SearchOffersScreen({super.key, this.account = AccountKind.customer});

  final AccountKind account;

  @override
  State<SearchOffersScreen> createState() => _SearchOffersScreenState();
}

class _SearchOffersScreenState extends State<SearchOffersScreen> {
  int _filter = 2;
  int _area = -1;
  bool _locating = false;

  Future<void> _nearby() async {
    setState(() => _locating = true);
    try {
      final location = await currentShopLocation();
      if (mounted) openShopResults(context, '', account: widget.account, location: location);
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not get your location. Allow location access or choose an area.')),
      );
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _useQuery(String value) {
    _search.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
  }

  void _openResults() {
    FocusScope.of(context).unfocus();
    final text = _search.text.trim();
    if (text.isEmpty) return;
    openShopResults(context, text, account: widget.account,
        mode: const ['all', 'area', 'shop', 'category'][_filter]);
  }

  static const _filters = <_Filter>[
    _Filter('All', Icons.percent_rounded, Color(0xFFFF3B4A)),
    _Filter('By Area', Icons.location_on_outlined, Color(0xFF7A4DFF)),
    _Filter('By Shop', Icons.storefront_rounded, Color(0xFFC026D3)),
    _Filter('By Category', Icons.grid_view_rounded, Color(0xFF7C3AED)),
  ];

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: const Color(0xFFF7F8FB),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  children: [
                    _SearchHeader(onLocation: _locating ? null : _nearby),
                    const SizedBox(height: 14),
                    _SearchField(
                      controller: _search,
                      onSubmit: _openResults,

                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        for (var i = 0; i < _filters.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          Expanded(
                            child: _FilterCard(
                              item: _filters[i],
                              selected: _filter == i,
                              onTap: () => setState(() => _filter = i),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 18),
                    _SectionTitle('Popular Searches', action: 'Clear All', onAction: _search.clear),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _SearchChip(icon: Icons.percent_rounded, iconColor: const Color(0xFFFF4B5C), label: '50% Off', onTap: () => _useQuery('50% Off')),
                        _SearchChip(icon: Icons.card_giftcard_rounded, iconColor: const Color(0xFFE85AA0), label: 'Buy 1 Get 1', onTap: () => _useQuery('Buy 1 Get 1')),
                        _SearchChip(icon: Icons.flatware_rounded, iconColor: const Color(0xFFE11D48), label: 'Combo Offer', onTap: () => _useQuery('Combo Offer')),
                        _SearchChip(icon: Icons.star_rounded, iconColor: const Color(0xFFF5A524), label: 'New Arrival', onTap: () => _useQuery('New Arrival')),
                        _SearchChip(icon: Icons.access_time_filled_rounded, iconColor: const Color(0xFF7C5CFF), label: 'Limited Time', onTap: () => _useQuery('Limited Time')),
                        _SearchChip(icon: Icons.local_offer_rounded, iconColor: const Color(0xFFE11D48), label: 'Discount', onTap: () => _useQuery('Discount')),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const _SectionTitle('Search by Area', icon: Icons.location_on, iconColor: Color(0xFF7C3AED)),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (var i = 0; i < _areas.length; i++) ...[
                            if (i > 0) const SizedBox(width: 8),
                            _AreaChip(
                              label: _areas[i].label,
                              selected: _area == i,
                              more: _areas[i].more,
                              onTap: () => setState(() {
                                _area = i;
                                _filter = 1;
                                _useQuery(_areas[i].label);
                              }),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const _SectionTitle('Search by Category', icon: Icons.grid_view_rounded, iconColor: Color(0xFFFF3B4A)),
                    const SizedBox(height: 10),
                    const _CategoryGrid(),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                child: _SearchButton(onTap: _openResults, label: _filter == 1 ? 'View Shops' : 'Search Offers'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Filter {
  const _Filter(this.label, this.icon, this.color);
  final String label;
  final IconData icon;
  final Color color;
}

class _Area {
  const _Area(this.label, {this.more = false});
  final String label;
  final bool more;
}

const _areas = <_Area>[
  _Area('Anna Nagar'),
  _Area('Bryant Nagar'),
  _Area('Millerpuram'),
  _Area('P&T Colony'),
  _Area('Muthiahpuram'),
];

class _SearchHeader extends StatelessWidget {
  const _SearchHeader({required this.onLocation});
  final VoidCallback? onLocation;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Material(
          color: const Color(0xFFF1F2F6),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => Navigator.maybePop(context),
            child: const SizedBox(
              width: 36,
              height: 36,
              child: Icon(Icons.arrow_back_rounded, size: 20, color: Color(0xFF222222)),
            ),
          ),
        ),
        const Expanded(
          child: Column(
            children: [
              Text.rich(
                TextSpan(
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A), height: 1.1),
                  children: [
                    TextSpan(text: 'Search '),
                    TextSpan(text: 'Offers', style: TextStyle(color: Color(0xFFFF2D3D))),
                  ],
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Find the best offers near you',
                style: TextStyle(color: Color(0xFF9AA0A8), fontSize: 12, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
        InkWell(
          onTap: onLocation,
          child: const SizedBox(
          width: 72,
          child: Column(
            children: [
              Icon(Icons.my_location_rounded, color: Color(0xFF2F6BFF), size: 18),
              SizedBox(height: 2),
              Text(
                'Use My\nLocation',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF2F6BFF), fontSize: 10, height: 1.15, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          ),
        ),
      ],
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onSubmit});

  final TextEditingController controller;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF3A8B8), width: 1.4),
      ),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, color: Color(0xFFB0B6C0), size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => onSubmit(),
              style: const TextStyle(color: Color(0xFF1A1A1A), fontSize: 13.5, fontWeight: FontWeight.w600),
              decoration: const InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                hintText: 'Search offers, shops, products...',
                hintStyle: TextStyle(color: Color(0xFFB0B6C0), fontSize: 13.5, fontWeight: FontWeight.w500),
              ),
            ),
          ),
          const Icon(Icons.mic_none_rounded, color: Color(0xFF9AA0A8), size: 22),
        ],
      ),
    );
  }
}

class _FilterCard extends StatelessWidget {
  const _FilterCard({required this.item, required this.selected, required this.onTap});

  final _Filter item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFFFE4E9) : const Color(0xFFF3F4F7),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: 74,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(item.icon, color: item.color, size: 22),
              const SizedBox(height: 6),
              Text(
                item.label,
                style: const TextStyle(color: Color(0xFF3A3A3A), fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {this.action = 'View All', this.onAction, this.icon, this.iconColor});

  final String title;
  final String action;
  final VoidCallback? onAction;
  final IconData? icon;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon, color: iconColor, size: 18),
          const SizedBox(width: 6),
        ],
        Text(
          title,
          style: const TextStyle(color: Color(0xFF1A1A1A), fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const Spacer(),
        GestureDetector(
          onTap: onAction,
          child: Text(
            action,
            style: const TextStyle(color: Color(0xFF2F6BFF), fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _SearchChip extends StatelessWidget {
  const _SearchChip({
    required this.icon,
    required this.iconColor,
    required this.label,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF3F4F7),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: iconColor, size: 16),
              const SizedBox(width: 6),
              Text(label, style: const TextStyle(color: Color(0xFF3A3A3A), fontSize: 12.5, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}

class _AreaChip extends StatelessWidget {
  const _AreaChip({required this.label, required this.selected, required this.onTap, this.more = false});

  final String label;
  final bool selected;
  final bool more;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFFFE4E9) : const Color(0xFFF3F4F7),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: selected ? const Color(0xFFFF3B4A) : const Color(0xFF3A3A3A),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (more) ...[
                const SizedBox(width: 2),
                Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: selected ? const Color(0xFFFF3B4A) : const Color(0xFF3A3A3A)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid();

  static const _items = <_Cat>[
    _Cat('Food & Drinks', Icons.lunch_dining_rounded, Color(0xFFFF9F1A)),
    _Cat('Fashion', Icons.checkroom_rounded, Color(0xFFE85A9B)),
    _Cat('Grocery', Icons.shopping_cart_rounded, Color(0xFF22C55E)),
    _Cat('Electronics', Icons.desktop_windows_rounded, Color(0xFF3B82F6)),
    _Cat('Beauty', Icons.spa_rounded, Color(0xFFE85AA0)),
    _Cat('Home Needs', Icons.home_rounded, Color(0xFFFF7A1A)),
    _Cat('Mobile &\nAccessories', Icons.smartphone_rounded, Color(0xFF3B82F6)),
    _Cat('Sports', Icons.sports_baseball_rounded, Color(0xFF3B82F6)),
  ];

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.82,
      ),
      itemBuilder: (context, index) {
        final item = _items[index];
        return DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFFF3F4F7),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(item.icon, color: item.color, size: 28),
              const SizedBox(height: 6),
              Text(
                item.label,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF3A3A3A), fontSize: 11, fontWeight: FontWeight.w600, height: 1.15),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Cat {
  const _Cat(this.label, this.icon, this.color);
  final String label;
  final IconData icon;
  final Color color;
}

class _SearchButton extends StatelessWidget {
  const _SearchButton({required this.onTap, required this.label});
  final String label;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFFF3B4A),
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: SizedBox(
          height: 52,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.search_rounded, color: Colors.white, size: 22),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
