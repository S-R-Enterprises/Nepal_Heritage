import 'package:flutter/material.dart';

import 'presentation/gems_pager.dart';

/// Route entry point kept for the router and dashboard links. The screen is
/// now the Discover / Camera / Memories pager from the implementation guide.
class GemsScreen extends StatelessWidget {
  const GemsScreen({super.key});

  @override
  Widget build(BuildContext context) => const GemsPager();
}
