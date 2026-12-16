import 'package:flutter/material.dart';

import '../widgets/coming_soon_view.dart';

class PaywallScreen extends StatelessWidget {
  const PaywallScreen({super.key, this.showCreditsFirst = false});

  /// Kept because other screens pass it when they open this page.
  final bool showCreditsFirst;

  @override
  Widget build(BuildContext context) =>
      const ComingSoonView(title: 'Go Premium', icon: Icons.workspace_premium);
}
