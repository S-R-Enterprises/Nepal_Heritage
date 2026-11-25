import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Returns to the screen the submission flow was opened from. Deep links have
/// no back stack, so fall back to the Hidden Gems dashboard instead stranding
/// the user on a form with no visible exit.
void exitGemFlow(BuildContext context) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go('/gems');
  }
}
