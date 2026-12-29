import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/language_menu.dart';
import '../widgets/offer_logo.dart';
import 'role_login_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xFF0B1220),
        body: Stack(
          fit: StackFit.expand,
          children: [
            const Image(
              image: AssetImage('assets/images/street.png'),
              fit: BoxFit.cover,
              alignment: Alignment.bottomCenter,
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xF70B1222),
                    Color(0xF20D1730),
                    Color(0xEE101C34),
                    Color(0xD0121A2C),
                    Color(0x66141C28),
                    Color(0x00101820),
                  ],
                  stops: [0.0, 0.30, 0.50, 0.68, 0.84, 0.96],
                ),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: constraints.maxHeight),
                      child: IntrinsicHeight(
                        child: Column(
                          children: [
                            const Align(
                              alignment: Alignment.centerRight,
                              child: Padding(
                                padding: EdgeInsets.only(right: 10, top: 2),
                                child: LanguageMenu(),
                              ),
                            ),
                            const SizedBox(height: 8),
                            const OfferLogo(size: 74),
                            const SizedBox(height: 12),
                            const Text.rich(
                              TextSpan(
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  height: 1.05,
                                  letterSpacing: -0.4,
                                ),
                                children: [
                                  TextSpan(text: 'Local '),
                                  TextSpan(
                                    text: 'Offer ',
                                    style: TextStyle(color: Color(0xFFFFB020)),
                                  ),
                                  TextSpan(text: 'Shop'),
                                ],
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Discover  •  Save  •  Shop Local',
                              style: TextStyle(
                                color: Color(0xE6FFFFFF),
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 0.2,
                              ),
                            ),
                            const SizedBox(height: 26),
                            const Text(
                              'Welcome! 👋',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 28,
                                fontWeight: FontWeight.w700,
                                height: 1.1,
                                fontFamilyFallback: ['Segoe UI Emoji', 'Segoe UI'],
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'How do you want to continue?',
                              style: TextStyle(
                                color: Color(0xF2FFFFFF),
                                fontSize: 15.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 18),
                              child: Column(
                                children: [
                                  _RoleCard(
                                    image: 'assets/images/customer_card.png',
                                    icon: Icons.person_rounded,
                                    iconColor: const Color(0xFFE4547A),
                                    iconBackground: const Color(0xFFF8D0DC),
                                    title: "I'm a Customer",
                                    subtitle:
                                        'Discover offers, deals and save money at local shops',
                                    onTap: () => _open(
                                      context,
                                      const CustomerLoginScreen(),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  _RoleCard(
                                    image: 'assets/images/owner_card.png',
                                    icon: Icons.storefront_rounded,
                                    iconColor: const Color(0xFFF59E0B),
                                    iconBackground: const Color(0xFFFFE3C4),
                                    title: "I'm a Shop Owner",
                                    subtitle:
                                        'Manage your shop, create offers and grow your business',
                                    onTap: () => _open(
                                      context,
                                      const ShopOwnerLoginScreen(),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            const SizedBox(height: 18),
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 8),
                              child: Row(
                                children: [
                                  _Feature(
                                    icon: Icons.location_on_rounded,
                                    label: 'Nearby\nOffers',
                                    color: Color(0xFFFFB020),
                                  ),
                                  _Feature(
                                    icon: Icons.percent_rounded,
                                    label: 'Best\nDeals',
                                    color: Color(0xFF3DDC84),
                                  ),
                                  _Feature(
                                    icon: Icons.storefront_rounded,
                                    label: 'Local\nShops',
                                    color: Color(0xFF5B8DEF),
                                  ),
                                  _Feature(
                                    icon: Icons.workspace_premium_rounded,
                                    label: 'Trusted\nBusiness',
                                    color: Color(0xFFFFC857),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            const _PageDots(),
                            SizedBox(height: constraints.maxHeight * 0.13),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.image,
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String image;
  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: const Color(0xFFFFF8F3),
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 132,
            child: Row(
              children: [
                Image.asset(
                  image,
                  width: 116,
                  height: 132,
                  fit: BoxFit.cover,
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 2, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: iconBackground,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(icon, color: iconColor, size: 16),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          title,
                          style: const TextStyle(
                            color: Color(0xFF1C1F26),
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF7B818C),
                            fontSize: 12,
                            height: 1.25,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(right: 6),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFFB0B6C0),
                    size: 26,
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

class _Feature extends StatelessWidget {
  const _Feature({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              height: 1.2,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _Dot(width: 18, color: Colors.white),
        SizedBox(width: 6),
        _Dot(width: 6, color: Color(0xB3FFFFFF)),
        SizedBox(width: 6),
        _Dot(width: 6, color: Color(0x80FFFFFF)),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.width, required this.color});

  final double width;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: 6,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
    );
  }
}
