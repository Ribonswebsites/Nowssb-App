# Teacher word recordings: how to add them back

**Update, Dec 11, 2026: Ohayo is back** (3 stages, rebuilt from Ribon's own
files with this pipeline; clean and reference files are byte-identical to the
ones shipped before). The other nine words are still out.

**Dec 11, 2026: every teacher word recording was removed from the app**
(Konnichiwa, Namaskar, Ohayo, Kudasai, Arigatou, Ragazzo, Abu Dhabi, plus the
older America, Washington and Ram Ram). Ribon adds them again himself. The
screens, cards, sections, photos and the background music beds all stayed;
with no recordings the Home, Practice, Library, Store and Player screens show
their empty states.

* The removal is the commit that deletes `flutter_app/assets/words/`. The
  last commit that still has the recordings is `ddd37cf` (restore a word with
  `git checkout ddd37cf -- flutter_app/assets/words/<word>`).
* `removed_dec11/client_words.before-removal.json` is the old
  `assets/content/client_words.json` with all 10 words (the exact format to
  copy), and `removed_dec11/spellings.txt` has Ribon's own stage spellings
  for the seven December words. Keep his spellings exactly.
* The source recordings stay on the box that built them
  (`/workspace/ribon-dec9/{unique,recordings}`); nothing there was deleted.

## Adding a word back

1. Build the stage files with `build_words_dec9.py` (cleans the take, trims it
   to the word, writes `<key>_stage<N>_clean.m4a` and the 16 kHz scoring
   reference `<key>_stage<N>_ref.wav`), then `master.py` (voice at -14 LUFS)
   and `mix.py` / `mix_chords.py` (the music versions, `_music.m4a` and
   `_music2..6.m4a`). `akshara_times.py` writes the syllable timings.
2. The mix rule for every stage: the music bed plays at the start, ducks
   under the voice in the middle, and comes back at the end. Voice -14 LUFS,
   bed -26 LUFS, hiss removed (arnndn).
3. Put the files in `assets/words/<key>/`, list the folder in `pubspec.yaml`
   (`- assets/words/<key>/`), and add the word's item to
   `assets/content/client_words.json` (same shape as the "before removal"
   file). The app picks up every stage in that file: "Stage 1", "Stage 2",
   "Stage 3" or more, with no code change.
4. Keep the word photo in `assets/word_photos` (photos were not removed).
5. Run the tests: the recording tests switch themselves back on as soon as
   `assets/words/` exists again.
