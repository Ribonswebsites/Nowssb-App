/// App Store / Play Store compliance: NowssB is a word, pronunciation and
/// listening practice app. No word, category or note may carry a health,
/// healing, medical, fitness or physical/mental benefit claim. Words loaded
/// from the server or the bundled catalog go through [claimFree] so an old
/// record can never show one.
library;

final RegExp kHealthClaimPattern = RegExp(
  r'heart\s*health|\bheal(s|ed|ing|er|ers|th|thy)?\b|\bhealth|muscle|fitness|'
  r'wellness|well-being|wellbeing|therap|\bcure(s|d)?\b|medical|medicin|'
  r'benefit|immun|anxiety|stress relief|blood pressure|energy boost|'
  r'mental clarity|depress|detox|vitality|hormon|testosterone|'
  r'nervous system|doctor|clinical|symptom|disease|diagnos|treatment|'
  r'first aid|reiki|\borgans?\b|digest|metabol|reproductive|\bbrain\b|'
  r'\blungs?\b|\bliver\b|solar plexus|\bpain relief|weight loss|insomnia',
  caseSensitive: false,
);

/// True when [text] makes a health / benefit claim.
bool hasHealthClaim(String text) => kHealthClaimPattern.hasMatch(text);

/// [text], or '' when it carries a health / benefit claim.
String claimFree(String text) => hasHealthClaim(text) ? '' : text;

/// [items] without any entry that carries a health / benefit claim.
List<String> claimFreeList(Iterable<String> items) =>
    [for (final s in items) if (!hasHealthClaim(s)) s];
