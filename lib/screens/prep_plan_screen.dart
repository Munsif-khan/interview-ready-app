import 'package:flutter/material.dart';

import '../widgets/coming_soon_view.dart';

class PrepPlanScreen extends StatelessWidget {
  const PrepPlanScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const ComingSoonView(title: 'My Preparation Plan', icon: Icons.checklist);
}
