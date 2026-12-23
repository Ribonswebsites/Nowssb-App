/// Ultra Simple (Normal #2) pictures. Ribon, Dec 23: no AI photos and no
/// word posters anywhere — the only picture is the NowssB Store
/// bag-with-headphones image, used again and again; everything else is
/// clean typography and surfaces.
library;

/// The one picture Ultra Simple shows.
const kUltraStoreImage = 'assets/store/nowssb-store-mark.png';

/// Kept for callers that index a pool: every slot is the Store image.
const kUltraPhotoPool = <String>[kUltraStoreImage];

/// The word's picture: always the Store image.
String? ultraOwnPhoto(String word) => kUltraStoreImage;

/// Hands out the picture for each card on one screen (always the Store
/// image).
class UltraPics {
  UltraPics([int start = 0]);

  String forWord(String word) => kUltraStoreImage;

  String next() => kUltraStoreImage;
}

/// The picture for [word] outside a list (detail pages, cart lines).
String ultraPhotoFor(String word) => kUltraStoreImage;
