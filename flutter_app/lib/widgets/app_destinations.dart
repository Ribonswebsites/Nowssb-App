/// Every real place in the app the Menu and Settings search can take you.
///
/// One list so the hamburger and Settings find the same things; each entry
/// either switches a bottom tab or opens a page — nothing here is a dead end.
library;

import 'package:flutter/material.dart';

import '../features/progress/my_progress_screen.dart';
import '../screens/about_page.dart';
import '../screens/app_settings.dart';
import '../screens/notifications_settings.dart';
import '../screens/player_settings.dart';
import '../screens/quotes_live.dart';
import '../screens/routine_insights.dart';
import '../screens/saved_words.dart';
import '../screens/sound_library.dart';
import '../screens/store/request_words.dart';
import '../screens/subscription.dart';
import '../screens/ultra/ultra_notes.dart';
import '../screens/ultra/ultra_quotes.dart';
import '../shell/nav_shell.dart';

class AppDest {
  const AppDest({
    required this.id,
    required this.icon,
    required this.overline,
    required this.title,
    required this.pill,
    required this.sub,
    this.tab,
    this.page,
    this.action,
    this.keywords = '',
  });

  final String id;
  final IconData icon;
  final String overline;
  final String title;
  final String pill;
  final String sub;

  /// Bottom tab to switch to (0 Connect, 1 Practice, 2 Library, 3 Store, 4 Profile).
  final int? tab;
  final WidgetBuilder? page;
  final void Function(BuildContext context)? action;
  final String keywords;

  bool matches(String q) {
    if (q.isEmpty) return true;
    final hay = '$title $overline $pill $sub $keywords'.toLowerCase();
    return q.toLowerCase().split(RegExp(r'\s+')).every(hay.contains);
  }
}

/// The hamburger's own destinations, in menu order.
final List<AppDest> menuDestinations = [
  const AppDest(id: 'practice', icon: Icons.self_improvement_rounded, overline: 'Practice', title: "Today's words", pill: 'Practice', sub: 'Tap a word and the player opens on it', tab: 1, keywords: 'meditate daily words play'),
  const AppDest(id: 'library', icon: Icons.library_music_outlined, overline: 'Library', title: 'Everything you can hear', pill: 'Library', sub: 'Saved words, playlists, now playing', tab: 2, keywords: 'saved playlist listen'),
  AppDest(id: 'sound', icon: Icons.graphic_eq_rounded, overline: 'Sound', title: 'Sound Library', pill: 'Root frequencies', sub: 'Tones and frequencies to listen to', page: (_) => const SoundLibraryScreen(), keywords: 'tones frequency listening'),
  AppDest(id: 'progress', icon: Icons.insights_outlined, overline: 'You', title: 'My Progress', pill: 'Today and streak', sub: 'Daily goal, schedule and practice numbers', page: (_) => const MyProgressScreen(), keywords: 'progress streak schedule goal'),
  AppDest(id: 'insights', icon: Icons.query_stats_rounded, overline: 'You', title: 'Practice Insights', pill: 'Minutes and streak', sub: 'Consistency, minutes and monthly progress', page: (_) => const RoutineInsightsScreen(), keywords: 'insights routine practice minutes streak monthly'),
  AppDest(id: 'saved', icon: Icons.bookmark_outline_rounded, overline: 'Library', title: 'Saved library', pill: 'Words you kept', sub: 'Open the words you saved from the player', page: (_) => const SavedWordsScreen(), keywords: 'saved words bookmarks library'),
  AppDest(id: 'notes', icon: Icons.edit_note_rounded, overline: 'Notes', title: 'My Notes', pill: 'Plans and reflections', sub: 'Open the notes you wrote', page: (_) => const UltraNotesPage(), keywords: 'notes journal plan reflection images'),
  AppDest(id: 'notes-calendar', icon: Icons.calendar_month_outlined, overline: 'Notes', title: 'Notes calendar', pill: 'By day', sub: 'See which day has a note and open it', page: (_) => const NotesCalendarPage(), keywords: 'calendar notes month day'),
  AppDest(id: 'quotes', icon: Icons.format_quote_rounded, overline: 'Quotes', title: 'Quotes', pill: 'Read', sub: 'Today’s line and the ones you saved', page: (_) => const UltraQuotesPage(), keywords: 'quotes reflection'),
  AppDest(id: 'quote-calendar', icon: Icons.event_outlined, overline: 'Quotes', title: 'Quote calendar', pill: 'Your month', sub: 'Which day, which quote', page: (_) => const NowssbQuoteCalendarPage(), keywords: 'calendar month quotes nowssb'),
  AppDest(id: 'science', icon: Icons.science_outlined, overline: 'Learn', title: 'Word Science', pill: 'The NowssB system', sub: 'How Prakrit words carry meaning', page: (_) => const AboutNowssbScreen(science: true), keywords: 'about prakrit learn system'),
  const AppDest(id: 'store', icon: Icons.shopping_bag_outlined, overline: 'Store', title: 'NowssB Store', pill: 'Words, meanings, eBooks', sub: 'Word Atelier, Meanings and eBooks', tab: 3, keywords: 'buy shop meaning atelier ebooks'),
  AppDest(id: 'plans', icon: Icons.workspace_premium_outlined, overline: 'Plans', title: 'Your plan', pill: 'Resonance, Frequency, Frequency X', sub: 'Compare and change plans', page: (_) => const SubscriptionScreen(), keywords: 'subscription premium upgrade billing'),
  const AppDest(id: 'profile', icon: Icons.person_outline_rounded, overline: 'You', title: 'Profile', pill: 'Account and plan', sub: 'Your name, photo and account', tab: 4, keywords: 'account me edit'),
  AppDest(id: 'settings', icon: Icons.settings_outlined, overline: 'Settings', title: 'Settings', pill: 'Player, look, alerts, account', sub: 'Everything you can change', page: (_) => const AppSettingsScreen(), keywords: 'preferences options'),
];

/// Settings pages the hamburger search can also reach directly.
final List<AppDest> settingsDestinations = [
  AppDest(id: 'notifications', icon: Icons.notifications_none_rounded, overline: 'Settings · Alerts', title: 'Notifications', pill: 'Daily words and reminders', sub: 'What this phone tells you', page: (_) => const NotificationsSettingsPage(), keywords: 'alerts push reminders'),
  AppDest(id: 'player', icon: Icons.equalizer_rounded, overline: 'Settings · Player', title: 'Player Settings', pill: 'Voice boost, sleep timer', sub: 'How words play', page: (_) => const PlayerSettingsScreen(), keywords: 'voice boost louder volume sleep timer mini player'),
  AppDest(id: 'request', icon: Icons.edit_note_rounded, overline: 'Words', title: 'Request Words', pill: 'Ask the atelier', sub: 'Request a word to be made', action: openRequestWords, keywords: 'request word atelier'),
];

/// Opens [d] from anywhere. [goTab] is the hamburger's own tab switcher.
void openDest(BuildContext context, AppDest d, {void Function(int tab)? goTab, bool replace = false}) {
  final nav = Navigator.of(context);
  if (d.tab != null) {
    if (goTab != null) {
      nav.pop();
      goTab(d.tab!);
    } else {
      NavScope.goTo(context, d.tab!);
    }
    return;
  }
  if (d.action != null) {
    d.action!(context);
    return;
  }
  final route = MaterialPageRoute<void>(builder: d.page!);
  if (replace) {
    nav.pushReplacement(route);
  } else {
    nav.push(route);
  }
}

