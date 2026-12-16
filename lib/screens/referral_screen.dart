import 'package:flutter/material.dart';

import '../widgets/coming_soon_view.dart';

class ReferralScreen extends StatelessWidget {
  const ReferralScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const ComingSoonView(title: 'Invite Friends', icon: Icons.card_giftcard);
}
