import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/google_logo.dart';
import '../widgets/language_menu.dart';
import 'customer_home_screen.dart';
import 'shop_owner_home_screen.dart';
import '../auth/auth_session.dart';
import 'phone_number_login_screen.dart';

class CustomerLoginScreen extends StatelessWidget {
  const CustomerLoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return RoleLoginScreen(
      role: 'customer',
      heroAsset: 'assets/images/customer_hero.png',
      backgroundColor: const Color(0xFF071410),
      accentColor: const Color(0xFF2BD67A),
      badgeIcon: Icons.person_rounded,
      badgeIconColor: Colors.white,
      title: 'Customer Login',
      subtitle: 'Sign in to discover amazing offers\nfrom local shops',
      benefits: [
        'Get exclusive local offers',
        'Save your favourite shops',
        'Receive latest deal updates',
      ],
      onContinue: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            settings: const RouteSettings(name: 'customer-home'),
            builder: (_) => const CustomerHomeScreen(),
          ),
        );
      },
    );
  }
}

class ShopOwnerLoginScreen extends StatelessWidget {
  const ShopOwnerLoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return RoleLoginScreen(
      role: 'owner',
      heroAsset: 'assets/images/owner_hero.png',
      backgroundColor: const Color(0xFF1C0E0A),
      accentColor: const Color(0xFFF6A01A),
      badgeIcon: Icons.storefront_rounded,
      badgeIconColor: const Color(0xFF3A220C),
      title: 'Shop Owner Login',
      subtitle: 'Sign in to manage your shop\nand offers easily',
      benefits: [
        'Create and manage offers',
        'Reach more local customers',
        'Track offer performance',
        'Grow your business',
      ],
      onContinue: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            settings: const RouteSettings(name: 'owner-home'),
            builder: (_) => const ShopOwnerHomeScreen(),
          ),
        );
      },
    );
  }
}

class RoleLoginScreen extends StatelessWidget {
  const RoleLoginScreen({
    super.key,
    required this.heroAsset,
    required this.backgroundColor,
    required this.accentColor,
    required this.badgeIcon,
    required this.badgeIconColor,
    required this.title,
    required this.subtitle,
    required this.benefits,
    this.onContinue,
    this.role = 'customer',
  });

  final String heroAsset;
  final Color backgroundColor;
  final Color accentColor;
  final IconData badgeIcon;
  final Color badgeIconColor;
  final String title;
  final String subtitle;
  final List<String> benefits;
  final VoidCallback? onContinue;
  final String role;

  Future<void> _google(BuildContext context) async {
    try {
      await signInGoogle(role);
      if (context.mounted) onContinue?.call();
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  static const double _badgeSize = 64;

  Future<void> _phone(BuildContext context) async {
    final continued = await Navigator.of(context).push<bool>(MaterialPageRoute(
      settings: RouteSettings(name: '$role-phone-login'),
      builder: (_) => PhoneNumberLoginScreen(role: role),
    ));
    if (continued == true && context.mounted) onContinue?.call();
  }

  @override
  Widget build(BuildContext context) {
    final Color bottomColor = Color.lerp(backgroundColor, Colors.black, 0.42)!;
    final double heroHeight =
        (MediaQuery.sizeOf(context).height * 0.32).clamp(220.0, 290.0);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: bottomColor,
        body: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [backgroundColor, bottomColor],
            ),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      children: [
                        SizedBox(
                          height: heroHeight,
                          width: double.infinity,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Positioned.fill(
                                child: ClipRect(
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      Image.asset(
                                        heroAsset,
                                        fit: BoxFit.cover,
                                        alignment: const Alignment(0, -0.15),
                                      ),
                                      DecoratedBox(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              Colors.black
                                                  .withValues(alpha: 0.28),
                                              Colors.transparent,
                                              Colors.transparent,
                                              backgroundColor.withValues(
                                                  alpha: 0.35),
                                              backgroundColor,
                                            ],
                                            stops: const [
                                              0.0,
                                              0.16,
                                              0.58,
                                              0.82,
                                              1.0,
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Positioned(
                                top: MediaQuery.paddingOf(context).top + 2,
                                left: 4,
                                right: 8,
                                child: Row(
                                  children: [
                                    IconButton(
                                      onPressed: () =>
                                          Navigator.maybePop(context),
                                      icon: const Icon(
                                        Icons.arrow_back_ios_new_rounded,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                    ),
                                    const Spacer(),
                                    const LanguageMenu(),
                                  ],
                                ),
                              ),
                              Positioned(
                                bottom: -_badgeSize / 2,
                                left: 0,
                                right: 0,
                                child: Center(
                                  child: Container(
                                    width: _badgeSize,
                                    height: _badgeSize,
                                    decoration: BoxDecoration(
                                      color: accentColor,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: accentColor.withValues(
                                              alpha: 0.35),
                                          blurRadius: 16,
                                          offset: const Offset(0, 6),
                                        ),
                                      ],
                                    ),
                                    child: Icon(
                                      badgeIcon,
                                      color: badgeIconColor,
                                      size: 30,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: _badgeSize / 2 + 10),
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 25,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          subtitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xD9FFFFFF),
                            fontSize: 14.5,
                            fontWeight: FontWeight.w500,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 22),
                          child: _ContinueButton(
                            label: 'Continue with Google',
                            leading: const GoogleLogo(size: 22),
                            onTap: () => _google(context),
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 22,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                  child: Divider(color: Color(0x66FFFFFF))),
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 12),
                                child: Text(
                                  'OR',
                                  style: TextStyle(
                                    color: Color(0xB3FFFFFF),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 1.1,
                                  ),
                                ),
                              ),
                              Expanded(
                                  child: Divider(color: Color(0x66FFFFFF))),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 22),
                          child: _ContinueButton(
                            label: 'Continue with Mobile Number',
                            leading: const CircleAvatar(
                                radius: 15,
                                backgroundColor: Color(0xFF1A1A1A),
                                child: Icon(Icons.phone_rounded,
                                    color: Colors.white, size: 16)),
                            onTap: () => _phone(context),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 22),
                          child: _BenefitCard(
                            accentColor: accentColor,
                            benefits: benefits,
                          ),
                        ),
                        const SizedBox(height: 12),
                        InkWell(
                          onTap: () => Navigator.maybePop(context),
                          borderRadius: BorderRadius.circular(8),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.arrow_back_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Change account type',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                        const SizedBox(height: 20),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 28),
                          child: Text.rich(
                            TextSpan(
                              style: TextStyle(
                                color: Color(0xB3FFFFFF),
                                fontSize: 12,
                                height: 1.45,
                                fontWeight: FontWeight.w400,
                              ),
                              children: [
                                TextSpan(
                                  text: 'By continuing, you agree to our\n',
                                ),
                                TextSpan(
                                  text: 'Terms of Service and Privacy Policy.',
                                  style: TextStyle(
                                    decoration: TextDecoration.underline,
                                    decorationColor: Color(0xD9FFFFFF),
                                    color: Color(0xE6FFFFFF),
                                  ),
                                ),
                              ],
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        SizedBox(
                          height: 14 + MediaQuery.paddingOf(context).bottom,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ContinueButton extends StatelessWidget {
  const _ContinueButton({
    required this.label,
    required this.leading,
    this.onTap,
  });

  final String label;
  final Widget leading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap ?? () {},
          child: SizedBox(
            height: 52,
            child: Row(
              children: [
                SizedBox(width: 52, child: Center(child: leading)),
                Expanded(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    style: const TextStyle(
                      color: Color(0xFF1A1A1A),
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 52),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BenefitCard extends StatelessWidget {
  const _BenefitCard({required this.accentColor, required this.benefits});

  final Color accentColor;
  final List<String> benefits;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Column(
        children: [
          for (var i = 0; i < benefits.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: accentColor,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    benefits[i],
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      height: 1.2,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
