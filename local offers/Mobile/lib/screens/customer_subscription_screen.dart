import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../subscription.dart';
import '../widgets/billing_purchase.dart';
import '../widgets/account_nav_bar.dart';
import 'customer_profile_screen.dart';

void openCustomerSubscription(BuildContext context) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const CustomerSubscriptionScreen()),
  );
}

bool ensureCustomerSubscribed(BuildContext context) {
  if (CustomerSubscription.active.value) return true;
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Subscribe to use the app')),
  );
  openCustomerSubscription(context);
  return false;
}

class CustomerSubscriptionScreen extends StatelessWidget {
  const CustomerSubscriptionScreen({super.key});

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
                            Text(
                              'Customer Subscription',
                              style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF312E81)),
                            ),
                            Text(
                              'Get more from your favourite local shops',
                              style: TextStyle(
                                  fontSize: 12, color: Color(0xFF9AA0A8)),
                            ),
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
                          'assets/images/customer_subscription_banner.png',
                          width: double.infinity,
                          fit: BoxFit.fitWidth,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _Perk(
                              icon: Icons.local_offer_rounded,
                              color: Color(0xFFFF4B7A),
                              wash: Color(0xFFFFE4EC),
                              label: 'Exclusive\nOffers'),
                          _Perk(
                              icon: Icons.storefront_rounded,
                              color: Color(0xFF3B82F6),
                              wash: Color(0xFFE7F0FF),
                              label: 'Follow\nShops'),
                          _Perk(
                              icon: Icons.notifications_rounded,
                              color: Color(0xFF22C55E),
                              wash: Color(0xFFDCFCE7),
                              label: 'Offer\nAlerts'),
                          _Perk(
                              icon: Icons.favorite_rounded,
                              color: Color(0xFFF59E0B),
                              wash: Color(0xFFFFF1DE),
                              label: 'Save\nFavourites'),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const _StandardPlan(),
                      const SizedBox(height: 16),
                      BillingPurchase(
                          onSuccess: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                  builder: (_) =>
                                      const CustomerSubscriptionSuccessScreen()))),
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

class CustomerSubscriptionSuccessScreen extends StatelessWidget {
  const CustomerSubscriptionSuccessScreen({super.key});

  void _goProfile(BuildContext context) {
    final navigator = Navigator.of(context);
    navigator.popUntil(
        (route) => route.settings.name == 'customer-home' || route.isFirst);
    navigator.push(
        MaterialPageRoute<void>(builder: (_) => const CustomerProfileScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: _lightTheme(),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: const Color(0xFF149447),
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
                const Text(
                  'Subscription\nSuccessful!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      height: 1.1,
                      fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Welcome to Standard Plan',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18)),
                  child: const Column(
                    children: [
                      Row(
                        children: [
                          _CrownBadge(),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text('Standard Plan',
                                style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF1E1B4B))),
                          ),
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
                      color: Colors.white,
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
                          icon: Icons.local_offer_rounded,
                          color: Color(0xFFFF4B7A),
                          wash: Color(0xFFFFE4EC),
                          title: 'Access to exclusive offers',
                          subtitle: 'Special member offers'),
                      _Benefit(
                          icon: Icons.notifications_rounded,
                          color: Color(0xFF3B82F6),
                          wash: Color(0xFFE7F0FF),
                          title: 'Priority notifications',
                          subtitle: 'Get alerts before others'),
                      _Benefit(
                          icon: Icons.percent_rounded,
                          color: Color(0xFF22C55E),
                          wash: Color(0xFFDCFCE7),
                          title: 'Extra discount coupons',
                          subtitle: 'Save more on every purchase'),
                      _Benefit(
                          icon: Icons.favorite_rounded,
                          color: Color(0xFFA855F7),
                          wash: Color(0xFFF3E8FF),
                          title: 'Save unlimited favourite offers',
                          subtitle: 'Keep your favourite offers'),
                      _Benefit(
                          icon: Icons.storefront_rounded,
                          color: Color(0xFFF59E0B),
                          wash: Color(0xFFFFF1DE),
                          title: 'Follow more shops',
                          subtitle: 'Get updates from your favourite shops'),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 52,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0E7A38),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () => popToHome(context, AccountKind.customer),
                    child: const Row(
                      children: [
                        Spacer(),
                        Text('Explore Local Offers',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: Colors.white)),
                        Spacer(),
                        Icon(Icons.arrow_forward_rounded, color: Colors.white),
                      ],
                    ),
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
                    onPressed: () => _goProfile(context),
                    child: const Text('Go to Profile',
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
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Color(0xFF4B5563),
                height: 1.2),
          ),
        ],
      ),
    );
  }
}

class _StandardPlan extends StatelessWidget {
  const _StandardPlan();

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
              _CrownBadge(),
              SizedBox(width: 10),
              Expanded(
                child: Text('Standard Plan',
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        color: Color(0xFF1E1B4B))),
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
          SizedBox(height: 12),
          Text('Your Benefits',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1E1B4B))),
          SizedBox(height: 8),
          _Benefit(
              icon: Icons.local_offer_rounded,
              color: Color(0xFFFF4B7A),
              wash: Color(0xFFFFE4EC),
              title: 'Access to exclusive offers',
              subtitle: 'Special member offers from local shops'),
          _Benefit(
              icon: Icons.notifications_rounded,
              color: Color(0xFF3B82F6),
              wash: Color(0xFFE7F0FF),
              title: 'Priority notifications',
              subtitle: 'Get alerts before others'),
          _Benefit(
              icon: Icons.percent_rounded,
              color: Color(0xFF22C55E),
              wash: Color(0xFFDCFCE7),
              title: 'Extra discount coupons',
              subtitle: 'Save more on every purchase'),
          _Benefit(
              icon: Icons.favorite_rounded,
              color: Color(0xFFA855F7),
              wash: Color(0xFFF3E8FF),
              title: 'Save unlimited favourite offers',
              subtitle: 'Keep your favourite offers'),
          _Benefit(
              icon: Icons.storefront_rounded,
              color: Color(0xFFF59E0B),
              wash: Color(0xFFFFF1DE),
              title: 'Follow more shops',
              subtitle: 'Get updates from your favourite shops'),
        ],
      ),
    );
  }
}

class _CrownBadge extends StatelessWidget {
  const _CrownBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
          color: const Color(0xFFFF2D6A),
          borderRadius: BorderRadius.circular(14)),
      child: const Icon(Icons.workspace_premium_rounded, color: Colors.white),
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
                      text: 'First 2 months FREE\n',
                      style: TextStyle(color: Color(0xFFE11D48))),
                  TextSpan(
                      text: 'Then ₹29/month', style: TextStyle(fontSize: 13)),
                ],
              ),
            ),
          ),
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
      height: 170,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
              top: 8,
              left: 24,
              child: _Confetti(color: Color(0xFFFFEB3B), angle: -0.4)),
          Positioned(
              top: 18,
              right: 36,
              child: _Confetti(color: Color(0xFFFF7043), angle: 0.5)),
          Positioned(
              top: 46,
              left: 70,
              child: _Confetti(color: Color(0xFF69F0AE), angle: 0.8)),
          Positioned(
              top: 40,
              right: 80,
              child: _Confetti(color: Color(0xFF448AFF), angle: -0.6)),
          Positioned(
              bottom: 28,
              left: 18,
              child: _Confetti(color: Color(0xFFFF4081), angle: 0.3)),
          Positioned(
              bottom: 36,
              right: 20,
              child: _Confetti(color: Color(0xFFFFC107), angle: -0.2)),
          Positioned(
              top: 70,
              right: 16,
              child: _Confetti(color: Color(0xFF7C4DFF), angle: 1)),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.workspace_premium_rounded,
                  color: Colors.white, size: 34),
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

class _Confetti extends StatelessWidget {
  const _Confetti({required this.color, required this.angle});

  final Color color;
  final double angle;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: Container(
          width: 8,
          height: 16,
          decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(2))),
    );
  }
}
