import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/billing_purchase.dart';
import '../widgets/account_nav_bar.dart';
import 'shop_profile_screen.dart';

void openOwnerSubscription(BuildContext context) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const SubscriptionScreen()),
  );
}

class SubscriptionScreen extends StatelessWidget {
  const SubscriptionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: _lightTheme(),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back_ios_new_rounded,
                            size: 20, color: Color(0xFF312E81)),
                      ),
                      const Expanded(
                        child: Column(
                          children: [
                            Text('Shop Owner Subscription',
                                style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF312E81))),
                            Text('Grow your business with Local Offer Shop',
                                style: TextStyle(
                                    fontSize: 12, color: Color(0xFF9AA0A8))),
                          ],
                        ),
                      ),
                      const SizedBox(width: 40),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.asset(
                            'assets/images/subscription_banner.png',
                            width: double.infinity,
                            fit: BoxFit.fitWidth),
                      ),
                      const SizedBox(height: 16),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _Perk(
                              icon: Icons.campaign_rounded,
                              color: Color(0xFF8B5CF6),
                              wash: Color(0xFFF3E8FF),
                              label: 'Post\nOffers'),
                          _Perk(
                              icon: Icons.bar_chart_rounded,
                              color: Color(0xFF22C55E),
                              wash: Color(0xFFDCFCE7),
                              label: 'Shop\nAnalytics'),
                          _Perk(
                              icon: Icons.groups_rounded,
                              color: Color(0xFFF59E0B),
                              wash: Color(0xFFFFF4DE),
                              label: 'Reach\nCustomers'),
                          _Perk(
                              icon: Icons.storefront_rounded,
                              color: Color(0xFFEC4899),
                              wash: Color(0xFFFCE7F3),
                              label: 'Build\nYour Brand'),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const _PlanCard(),
                      const SizedBox(height: 16),
                      BillingPurchase(
                          onSuccess: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                  builder: (_) =>
                                      const SubscriptionSuccessScreen()))),
                      const SizedBox(height: 10),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.lock_outline,
                              size: 14, color: Color(0xFF9AA0A8)),
                          SizedBox(width: 4),
                          Text('Manual renewal   |   Secure Payment',
                              style: TextStyle(
                                  color: Color(0xFF9AA0A8), fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SubscriptionSuccessScreen extends StatelessWidget {
  const SubscriptionSuccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: _lightTheme(),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: const Color(0xFF128A45),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_ios_new_rounded,
                        color: Colors.white),
                  ),
                ),
                const _SuccessHero(),
                const SizedBox(height: 8),
                const Text('Subscription\nSuccessful!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        height: 1.1,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                const Text('Welcome to Business Plan',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: const Color(0xFFF4F7FF),
                      borderRadius: BorderRadius.circular(18)),
                  child: const Column(
                    children: [
                      Row(
                        children: [
                          _ShopBadge(),
                          SizedBox(width: 10),
                          Expanded(
                              child: Text('Business Plan',
                                  style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF1E1B4B)))),
                          DecoratedBox(
                            decoration: BoxDecoration(
                                color: Color(0xFFDCFCE7),
                                borderRadius:
                                    BorderRadius.all(Radius.circular(12))),
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              child: Text('Active',
                                  style: TextStyle(
                                      color: Color(0xFF16A34A),
                                      fontWeight: FontWeight.w700)),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 10),
                      _PriceStrip(),
                      SizedBox(height: 10),
                      SubscriptionReceipt(),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
                  decoration: BoxDecoration(
                      color: const Color(0xFFF7F8FF),
                      borderRadius: BorderRadius.circular(18)),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Your Benefits',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1E1B4B))),
                      SizedBox(height: 8),
                      _Benefit(
                          icon: Icons.all_inclusive,
                          color: Color(0xFF22C55E),
                          wash: Color(0xFFDCFCE7),
                          title: 'Unlimited offers for your shop',
                          subtitle: 'Add as many offers as you want'),
                      _Benefit(
                          icon: Icons.storefront_outlined,
                          color: Color(0xFFEC4899),
                          wash: Color(0xFFFCE7F3),
                          title: 'Featured in search results',
                          subtitle: 'Get more visibility'),
                      _Benefit(
                          icon: Icons.image_outlined,
                          color: Color(0xFFEF4444),
                          wash: Color(0xFFFEE2E2),
                          title: 'Custom shop banner',
                          subtitle: 'Highlight your brand'),
                      _Benefit(
                          icon: Icons.bar_chart_rounded,
                          color: Color(0xFF3B82F6),
                          wash: Color(0xFFDBEAFE),
                          title: 'Advanced offer analytics',
                          subtitle: 'Track your performance'),
                      _Benefit(
                          icon: Icons.groups_outlined,
                          color: Color(0xFFF59E0B),
                          wash: Color(0xFFFFF4DE),
                          title: 'Customer insights',
                          subtitle: 'Understand your customers'),
                      _Benefit(
                          icon: Icons.headset_mic_outlined,
                          color: Color(0xFFF59E0B),
                          wash: Color(0xFFFFEDD5),
                          title: 'Priority support',
                          subtitle: 'Get quick assistance'),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 52,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF16A34A),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14))),
                    onPressed: () => popToHome(context, AccountKind.owner),
                    child: const Text('Go to Dashboard    →',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800)),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 52,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF1E3A8A),
                      side: const BorderSide(color: Color(0xFFBFDBFE)),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () =>
                        openShopProfile(context, account: AccountKind.owner),
                    child: const Text('View My Shop',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

ThemeData _lightTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    fontFamily: 'Poppins',
    fontFamilyFallback: const ['Segoe UI', 'Roboto'],
    scaffoldBackgroundColor: Colors.white,
  );
}

class _Perk extends StatelessWidget {
  const _Perk(
      {required this.icon,
      required this.color,
      required this.wash,
      required this.label});

  final IconData icon;
  final Color color;
  final Color wash;
  final String label;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 76,
      child: Column(
        children: [
          CircleAvatar(
              radius: 26,
              backgroundColor: wash,
              child: Icon(icon, color: color)),
          const SizedBox(height: 6),
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF4B5563),
                  height: 1.2)),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: const Color(0xFFFFF1F5),
          borderRadius: BorderRadius.circular(18)),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _ShopBadge(),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('BUSINESS PLAN',
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: Color(0xFF1E1B4B))),
                    Text('Take your business to next level',
                        style:
                            TextStyle(color: Color(0xFF9AA0A8), fontSize: 12)),
                  ],
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                    color: Color(0xFFFF4D73),
                    borderRadius: BorderRadius.all(Radius.circular(14))),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Text('Most Popular',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          _PriceStrip(),
          SizedBox(height: 10),
          _Check('Unlimited offers for your shop'),
          _Check('Featured in search results'),
          _Check('Custom shop banner'),
          _Check('Advanced offer analytics'),
          _Check('Customer insights'),
          _Check('Priority support'),
        ],
      ),
    );
  }
}

class _ShopBadge extends StatelessWidget {
  const _ShopBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
          color: const Color(0xFFFF2D6A),
          borderRadius: BorderRadius.circular(14)),
      child: const Icon(Icons.storefront_rounded, color: Colors.white),
    );
  }
}

class _PriceStrip extends StatelessWidget {
  const _PriceStrip();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
          color: const Color(0xFFFFE4EC),
          borderRadius: BorderRadius.circular(12)),
      child: const Row(
        children: [
          Icon(Icons.card_giftcard, color: Color(0xFFE11D48)),
          SizedBox(width: 8),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: TextStyle(
                    color: Color(0xFF1E1B4B),
                    fontWeight: FontWeight.w800,
                    fontSize: 15),
                children: [
                  TextSpan(
                      text: '1st month only ₹199\n',
                      style: TextStyle(color: Color(0xFFE11D48))),
                  TextSpan(
                      text: 'After that ₹899/month',
                      style: TextStyle(fontSize: 13)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Check extends StatelessWidget {
  const _Check(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: Color(0xFF22C55E), size: 18),
          const SizedBox(width: 8),
          Text(text,
              style: const TextStyle(
                  color: Color(0xFF312E81), fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit(
      {required this.icon,
      required this.color,
      required this.wash,
      required this.title,
      required this.subtitle});

  final IconData icon;
  final Color color;
  final Color wash;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          CircleAvatar(
              radius: 18,
              backgroundColor: wash,
              child: Icon(icon, color: color, size: 18)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, color: Color(0xFF1E1B4B))),
                Text(subtitle,
                    style: const TextStyle(
                        color: Color(0xFF9AA0A8), fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SuccessHero extends StatelessWidget {
  const _SuccessHero();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 150,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(top: 10, left: 30, child: _Dot(color: Color(0xFFFFEB3B))),
          Positioned(top: 24, right: 40, child: _Dot(color: Color(0xFFFF7043))),
          Positioned(top: 70, left: 12, child: _Dot(color: Color(0xFF69F0AE))),
          Positioned(
              bottom: 20, right: 24, child: _Dot(color: Color(0xFF448AFF))),
          Positioned(
              bottom: 30, left: 70, child: _Dot(color: Color(0xFFFF4081))),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.storefront_rounded, color: Colors.white, size: 28),
              SizedBox(height: 4),
              CircleAvatar(
                radius: 36,
                backgroundColor: Colors.white,
                child: Icon(Icons.check_rounded,
                    color: Color(0xFF16A34A), size: 42),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
        width: 10,
        height: 18,
        decoration: BoxDecoration(
            color: color, borderRadius: BorderRadius.circular(2)));
  }
}
