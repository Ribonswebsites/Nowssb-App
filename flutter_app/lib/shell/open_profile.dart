/// Opens the signed-in user's Profile page.
///
/// The actual builder is installed from [nav_shell] (which already imports
/// Profile) so this file can be used by [UserAvatar] without an import cycle.
library;

import 'package:flutter/material.dart';

/// Set once at app start (see nav_shell). Tests may assign a stub.
void Function(BuildContext context)? kOpenUserProfile;

void openUserProfile(BuildContext context) {
  final open = kOpenUserProfile;
  if (open != null) {
    open(context);
    return;
  }
  // App has not installed the opener yet (early test). Do nothing.
}
