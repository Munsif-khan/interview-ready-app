import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../screens/paywall_screen.dart';
import '../utils/app_routes.dart';
import '../utils/constants.dart';
import '../utils/theme.dart';

/// Small chip with the credit balance (or "PRO" for premium users).
class CreditsBadge extends StatelessWidget {
  const CreditsBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().userModel;
    final premium = user?.isPremium ?? false;
    final credits = user?.credits ?? 0;

    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        AppRoute.fade(PaywallScreen(showCreditsFirst: !premium)),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: context.orangeHighlight,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.orange.o(0.5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(premium ? Icons.workspace_premium : Icons.bolt,
                size: 18, color: AppColors.orange),
            const SizedBox(width: 4),
            Text(
              premium ? 'PRO' : '$credits',
              style: const TextStyle(
                color: AppColors.orange,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
