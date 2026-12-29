import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/account_nav_bar.dart';
import 'shop_profile_screen.dart';

void openOfferResults(BuildContext context, String query, {AccountKind account = AccountKind.customer}) {
  final text = query.trim();
  if (text.isEmpty) return;
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => OfferResultsScreen(query: text, account: account)),
  );
}

class OfferResultsScreen extends StatefulWidget {
  const OfferResultsScreen({super.key, required this.query, this.account = AccountKind.customer});

  final String query;
  final AccountKind account;

  @override
  State<OfferResultsScreen> createState() => _OfferResultsScreenState();
}

class _OfferResultsScreenState extends State<OfferResultsScreen> {
  int _tab = 0;
  bool _grid = true;
  late String _query;
  late final TextEditingController _search;

  @override
  void initState() {
    super.initState();
    _query = widget.query;
    _search = TextEditingController(text: widget.query);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _applySearch() {
    final text = _search.text.trim();
    if (text.isEmpty) return;
    setState(() => _query = text);
  }

  static const _tabs = ['All (56)', 'Shops (22)', 'Food (18)', 'Fashion (8)'];

  static const _offers = <_Offer>[
    _Offer(
      image: 'assets/images/offer_burger.png',
      shop: 'Fresh Bites Restaurant',
      title: 'Burger Combo @ ₹199',
      rating: '4.5 (320)',
      distance: '500 m',
      tags: ['Burger', 'Fast Food', 'Beverages'],
      mark: _Mark.freshBites,
    ),
    _Offer(
      image: 'assets/images/offer_pizza.png',
      shop: "Domino's",
      title: 'Flat 50% OFF on Pizzas',
      rating: '4.2 (210)',
      distance: '1.2 km',
      tags: ['Pizza', 'Fast Food', 'Beverages'],
      mark: _Mark.dominos,
    ),
    _Offer(
      image: 'assets/images/offer_kfc.png',
      shop: 'KFC',
      title: 'Buy 1 Get 1 Free on Chicken Bucket',
      rating: '4.4 (510)',
      distance: '800 m',
      tags: ['Chicken', 'Burger', 'Fast Food'],
      mark: _Mark.kfc,
    ),
    _Offer(
      image: 'assets/images/offer_meals.png',
      shop: 'Hotel Sri Murugan',
      title: 'Special Meals @ ₹90',
      rating: '4.1 (180)',
      distance: '1.5 km',
      tags: ['Meals', 'South Indian', 'Veg'],
      mark: _Mark.murugan,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: const Color(0xFFF6F7FB),
        body: Column(
          children: [
            Expanded(
              child: SafeArea(
                bottom: false,
                child: Column(
            children: [
              _ResultsHeader(query: _query),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _QueryField(
                  controller: _search,
                  onSubmit: _applySearch,
                  onClear: () => _search.clear(),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _tabs.length + 1,
                  separatorBuilder: (context, index) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    if (index == _tabs.length) {
                      return const _MoreChip();
                    }
                    return _ResultTab(
                      label: _tabs[index],
                      selected: _tab == index,
                      onTap: () => setState(() => _tab = index),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              _FilterRow(
                grid: _grid,
                onGrid: () => setState(() => _grid = true),
                onList: () => setState(() => _grid = false),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                  itemCount: _offers.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: _grid ? 2 : 1,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: _grid ? 0.62 : 1.35,
                  ),
                  itemBuilder: (context, index) => _OfferCard(offer: _offers[index], account: widget.account),
                ),
              ),
            ],
                ),
              ),
            ),
            AccountNavBar(
              account: widget.account,
              onHome: () => popToHome(context, widget.account),
            ),
          ],
        ),
      ),
    );
  }
}

class _Offer {
  const _Offer({
    required this.image,
    required this.shop,
    required this.title,
    required this.rating,
    required this.distance,
    required this.tags,
    required this.mark,
  });

  final String image;
  final String shop;
  final String title;
  final String rating;
  final String distance;
  final List<String> tags;
  final _Mark mark;
}

enum _Mark { freshBites, dominos, kfc, murugan }

class _ResultsHeader extends StatelessWidget {
  const _ResultsHeader({required this.query});

  final String query;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 12, 0),
      child: Row(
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
          Expanded(
            child: Column(
              children: [
                _QueryTitle(query: query),
                const SizedBox(height: 2),
                const Text(
                  '56 offers found near you',
                  style: TextStyle(color: Color(0xFF9AA0A8), fontSize: 12, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE6E8EE)),
            ),
            child: const Row(
              children: [
                Icon(Icons.tune_rounded, size: 16, color: Color(0xFF3A3A3A)),
                SizedBox(width: 4),
                Text('Filter', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QueryTitle extends StatelessWidget {
  const _QueryTitle({required this.query});

  final String query;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A), height: 1.1);
    final match = RegExp(r'^(\d+\s*%)\s*(.*)$').firstMatch(query.trim());
    final percent = match?.group(1);
    final rest = match?.group(2)?.trim() ?? '';
    return Text.rich(
      TextSpan(
        style: style,
        children: percent == null
            ? [TextSpan(text: query)]
            : [
                TextSpan(text: percent, style: const TextStyle(color: Color(0xFFFF2D3D))),
                if (rest.isNotEmpty) TextSpan(text: ' $rest'),
              ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
    );
  }
}

class _QueryField extends StatelessWidget {
  const _QueryField({required this.controller, required this.onSubmit, required this.onClear});

  final TextEditingController controller;
  final VoidCallback onSubmit;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF3A8B8), width: 1.3),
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
              style: const TextStyle(color: Color(0xFF1A1A1A), fontSize: 14, fontWeight: FontWeight.w600),
              decoration: const InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                hintText: 'Type an offer',
                hintStyle: TextStyle(color: Color(0xFFB0B6C0), fontSize: 14, fontWeight: FontWeight.w500),
              ),
            ),
          ),
          GestureDetector(
            onTap: onClear,
            child: const Icon(Icons.close_rounded, color: Color(0xFF9AA0A8), size: 20),
          ),
        ],
      ),
    );
  }
}

class _ResultTab extends StatelessWidget {
  const _ResultTab({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFFFE4E9) : const Color(0xFFF3F4F7),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? const Color(0xFFFF3B4A) : const Color(0xFF3A3A3A),
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _MoreChip extends StatelessWidget {
  const _MoreChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(color: const Color(0xFFF3F4F7), borderRadius: BorderRadius.circular(18)),
      child: const Row(
        children: [
          Text('More', style: TextStyle(color: Color(0xFF3A3A3A), fontSize: 13, fontWeight: FontWeight.w700)),
          Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: Color(0xFF3A3A3A)),
        ],
      ),
    );
  }
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({required this.grid, required this.onGrid, required this.onList});

  final bool grid;
  final VoidCallback onGrid;
  final VoidCallback onList;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          const Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _DropPill(icon: Icons.location_on_outlined, label: 'Thoothukudi'),
                  SizedBox(width: 6),
                  _DropPill(icon: Icons.adjust_rounded, label: 'Within 5 km'),
                  SizedBox(width: 6),
                  _DropPill(icon: Icons.swap_vert_rounded, label: 'Sort'),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          _ViewToggle(grid: grid, onGrid: onGrid, onList: onList),
        ],
      ),
    );
  }
}

class _DropPill extends StatelessWidget {
  const _DropPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE6E8EE))),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: const Color(0xFF3A3A3A)),
          const SizedBox(width: 3),
          Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A))),
          const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: Color(0xFF3A3A3A)),
        ],
      ),
    );
  }
}

class _ViewToggle extends StatelessWidget {
  const _ViewToggle({required this.grid, required this.onGrid, required this.onList});

  final bool grid;
  final VoidCallback onGrid;
  final VoidCallback onList;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: onGrid,
          child: Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: grid ? const Color(0xFFFF3B4A) : Colors.white,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.grid_view_rounded, size: 16, color: grid ? Colors.white : const Color(0xFF8E8E93)),
          ),
        ),
        const SizedBox(width: 4),
        GestureDetector(
          onTap: onList,
          child: Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: grid ? Colors.white : const Color(0xFFFF3B4A),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.view_list_rounded, size: 18, color: grid ? const Color(0xFF8E8E93) : Colors.white),
          ),
        ),
      ],
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.offer, required this.account});

  final _Offer offer;
  final AccountKind account;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => openShopProfile(context, account: account),
      child: DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 10, offset: Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              child: Image.asset(offer.image, width: double.infinity, fit: BoxFit.cover),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _ShopLogo(mark: offer.mark),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        offer.shop,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  offer.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: Color(0xFF6B7280), height: 1.2),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.star_rounded, color: Color(0xFFF5B400), size: 14),
                    const SizedBox(width: 2),
                    Text(offer.rating, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF3A3A3A))),
                    const Spacer(),
                    const Icon(Icons.location_on, color: Color(0xFF3B82F6), size: 13),
                    const SizedBox(width: 2),
                    Text(offer.distance, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF3A3A3A))),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [for (final tag in offer.tags) _Tag(tag)],
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(color: const Color(0xFFFFF1F3), borderRadius: BorderRadius.circular(10)),
      child: Text(label, style: const TextStyle(color: Color(0xFFE11D48), fontSize: 10, fontWeight: FontWeight.w600)),
    );
  }
}

class _ShopLogo extends StatelessWidget {
  const _ShopLogo({required this.mark});
  final _Mark mark;

  @override
  Widget build(BuildContext context) {
    return switch (mark) {
      _Mark.freshBites => const _CircleMark(color: Color(0xFF1F7A45), text: 'FB'),
      _Mark.dominos => const _CircleMark(color: Color(0xFF0066A1), text: 'D', accent: Color(0xFFE31837)),
      _Mark.kfc => const _CircleMark(color: Color(0xFFE4002B), text: 'KFC'),
      _Mark.murugan => const _CircleMark(color: Color(0xFFE4572E), text: 'SM'),
    };
  }
}

class _CircleMark extends StatelessWidget {
  const _CircleMark({required this.color, required this.text, this.accent});

  final Color color;
  final String text;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: accent == null ? null : Border.all(color: accent!, width: 2),
      ),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.w800),
      ),
    );
  }
}
