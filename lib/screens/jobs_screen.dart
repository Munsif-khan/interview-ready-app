import 'package:flutter/material.dart';

import '../widgets/coming_soon_view.dart';

class JobsScreen extends StatelessWidget {
  const JobsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const ComingSoonView(title: 'Jobs', icon: Icons.work);
}
