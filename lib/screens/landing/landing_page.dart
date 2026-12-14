import 'package:flutter/material.dart';

import '../../core/app_theme.dart';

class LandingPage extends StatelessWidget {
  final VoidCallback? onSignUp;
  final VoidCallback? onSignIn;
  final VoidCallback? onViewDemo;

  const LandingPage({super.key, this.onSignUp, this.onSignIn, this.onViewDemo});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = context.isDarkMode ? scheme.primary : const Color(0xFF1976D2);
    return Scaffold(
      backgroundColor: context.kitSurface,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned(
              top: 8,
              right: 12,
              child: ThemeToggleButton(tooltip: 'Switch theme'),
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth >= 900) {
                  return _buildDesktopLayout(context, accent);
                } else {
                  return _buildMobileLayout(context, accent);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDesktopLayout(BuildContext context, Color accent) {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 80),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ASHTHVINAYAK\nINTERNATIONAL SCHOOL',
                  style: TextStyle(
                    fontSize: 29,
                    height: 1.1,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Complete School Management System for Modern Indian Schools',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w400,
                    color: context.kitInk,
                  ),
                ),
                const SizedBox(height: 40),
                _buildFeaturesList(context),
                const SizedBox(height: 40),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: onSignIn,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'Sign In',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: onSignUp,
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: accent, width: 2),
                          foregroundColor: accent,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'Sign Up',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextButton.icon(
                        onPressed: onViewDemo,
                        icon: const Icon(Icons.visibility_outlined, size: 18),
                        label: const Text('View demo'),
                        style: TextButton.styleFrom(
                          foregroundColor: accent,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        Expanded(
          flex: 1,
          child: Center(
            child: Container(
              width: 360,
              height: 360,
              margin: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: context.kitWash(accent, light: .08, dark: .16),
                borderRadius: BorderRadius.circular(32),
              ),
              child: Center(
                child: Icon(
                  Icons.account_balance_outlined,
                  color: accent,
                  size: 150,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMobileLayout(BuildContext context, Color accent) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  'ASHTHVINAYAK\nINTERNATIONAL SCHOOL',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 25,
                    height: 1.1,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Complete School Management System for Modern Indian Schools',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w400,
              color: context.kitInk,
            ),
          ),
          const SizedBox(height: 40),
          _buildFeaturesList(context),
          const SizedBox(height: 40),
          Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: onSignIn,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Sign In',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: onSignUp,
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: accent, width: 2),
                    foregroundColor: accent,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Sign Up',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                  onPressed: onViewDemo,
                  icon: const Icon(Icons.visibility_outlined, size: 18),
                  label: const Text('Explore the dashboard demo'),
                  style: TextButton.styleFrom(
                    foregroundColor: accent,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturesList(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFeatureRow(context, 'CBSE & ICSE Exam Management'),
        const SizedBox(height: 12),
        _buildFeatureRow(context, 'Integrated Fee Collection'),
        const SizedBox(height: 12),
        _buildFeatureRow(context, 'Parent Mobile App'),
        const SizedBox(height: 12),
        _buildFeatureRow(context, 'Digital Certificates'),
      ],
    );
  }

  Widget _buildFeatureRow(BuildContext context, String text) {
    return Row(
      children: [
        const Icon(Icons.check_circle, color: Color(0xFF4CAF50), size: 20),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w400,
              color: context.kitInk,
            ),
          ),
        ),
      ],
    );
  }
}
