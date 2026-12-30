# Asset credits (flutter_app/assets)

Sources of the media bundled into the Flutter app. Add a row before bundling
anything new. Code/animation licences are in `../ATTRIBUTIONS.md`.

## Library (Saved Words) — `assets/library/` (Dec 30, 2026)

Original images and a short studio loop generated for NowssB. No third-party source, no creator footage, logos, or watermarks. Owner approved generated Library media on Dec 30, 2026.

| File | Notes |
|---|---|
| `studio-canvas.jpg` | Near-white studio canvas shared by Classic and Grove Library. JPEG poster and still fallback, 720×1280, about 12 KB. |
| `studio-light.mp4` | Three-second muted studio-light loop, 360×640, 8 fps, baseline H.264, about 15 KB. Plays as Library canvas motion; the still is the poster. |
| `token-butter.jpg`, `token-blue.jpg`, `token-cream.jpg`, `token-charcoal.jpg` | Original sound-meditation singing bowls, butter, slate, cream, and charcoal, with the lower half dissolved into a long frosted wash. No headphones. Used as Library card art when a word has no picture of its own. JPEG 640×853, each under 45 KB. |

| Asset | Source | Notes |
|---|---|---|
| `flutter_video/signature_words.mp4` | Supplied by Ribon Patil (NowssB owner), Oct 23 2026 | Signature Store "Words & Meanings" door. Re-encoded 960×540, H.264, muted, ~2.7 MB |
| `practice/practice_eval_waveform.mp4` | Supplied with the evaluating-screen feedback, Dec 29 2026 | 5 s evaluating waveform. Re-encoded 1080×300, H.264 Main 3.1, yuv420p, muted, faststart, for iOS and Android |
| `practice/practice_eval_waveform_poster.png` | Supplied with the evaluating-screen feedback, Dec 29 2026 | Still used while the waveform film opens and in screenshots |
| `tv/home-words-tv.mp4` | Supplied by Ribon Patil (NowssB owner), Oct 2026 | Home TV card "Words & meanings" clip |
| NowssB coin / NowssB store mark art | NowssB original brand art | Keep the original coin image |
| `video/*.mp4` and `*-poster.webp` | NowssB project videos (shared with the website, `../assets/video`) | Many are generated "grok_video" clips made for NowssB |
| Symlinked folders (`banners`, `store`, `signature`, `meanings`, `ebooks`, `fashion`, `footer`, `frames`, `gifts`, `player`, `progress`, `routine`, `certificates`) | NowssB project art in the repo root `assets/` | Shared with the website |
| `anim/thinking/`, `anim/loaders/` | Not yet traced | See `../ATTRIBUTIONS.md` |
| `fonts/Anton-Regular.ttf` | Anton by Vernon Adams, Google Fonts, SIL Open Font License 1.1 (`fonts/OFL-Anton.txt`) | Home "Daily Quote" poster type |
| `fonts/CormorantGaramond-Variable.ttf` | Cormorant Garamond by Christian Thalmann, Google Fonts, SIL OFL 1.1 (`fonts/OFL-CormorantGaramond.txt`) | Home "Breathe" card |
| `fonts/NotoSansDevanagari-Light.ttf`, `fonts/NotoSansDevanagari-Regular.ttf`, `fonts/NotoSansDevanagari-SemiBold.ttf` | Noto Sans Devanagari by The Noto Project Authors, Google Fonts, SIL Open Font License 1.1 (`fonts/OFL-NotoSansDevanagari.txt`) | Devanagari stage spellings in the Player and Practice |
| `icons/notif/*.svg` | Original line icons drawn for NowssB (no third-party source) | In-app notification pop-up category icons |
| `icons/notif/pictures/*.jpg` | Composed notification pictures. Routine uses the existing landscape `images/breath_room.jpg`, a calm meditation room. The other nine fills are original 16:9 photographs of people meditating, generated for NowssB on Dec 30 2026 (Grok Bot image generation) and kept in `tools/notif-picture-sources/`. No third-party source, no bowls, no logos, no headphones, no orbs. | Android big-picture notification artwork |
| `home/dl/dl-depth-breath.webp`, `dl-depth-sound.webp`, `dl-depth-sleep.webp` | NowssB in-house art, made for the app (first added in d387ff63, Nov 3 2026; replaced with the wider figures in 9403e93e by Ribon Patil, Nov 6 2026). The commits record no third-party source, so no outside licence is claimed | Normal-home hero Depth cards (Breath, Sound, Sleep) in `lib/screens/normal/calm_hero.dart` |
| `icons/search.webp` | Supplied by Ribon Patil (NowssB owner); restored to `flutter_app/assets/icons` in fb96308c, Oct 20 2026. No third-party source recorded | Search button icon (Fashion home hero, Store cards) |

## Meditation photos — `assets/home/ez/` (Oct 31, 2026)

Free photos under the [Pexels licence](https://www.pexels.com/license/): free to use, modification allowed, no attribution required (credited anyway). Resized to 720 px and re-encoded as WebP (each under 70 KB).

| File | Photo | Photographer |
|---|---|---|
| ez-med-beach.webp | [Man Meditating at the Beach](https://www.pexels.com/photo/man-meditating-at-the-beach-5992566/) | Tima Miroshnichenko |
| ez-med-lotus-white.webp | [Serene plus size female meditating in Lotus pose](https://www.pexels.com/photo/serene-plus-size-female-meditating-in-lotus-pose-6975413/) | SHVETS production |
| ez-med-candle.webp | [Lighted Candle Beside a Tibetan Singing Bowl](https://www.pexels.com/photo/lighted-candle-beside-a-tibetan-singing-bowl-7303281/) | Cup of Couple |
| ez-med-focus.webp | Original portrait generated for NowssB (Grok Bot image generation, Nov 12 2026); photoreal man seated in meditation, cream linen, soft white studio. Resized to 720 px WebP. | Focus today portrait for the **sage** palette (replaced `ez-med-lotus-white.webp`) on the Profile "Your practice mind" card. `ez-med-lotus-white.webp` remains in the folder for other surfaces (Sound Library glass). No third-party source; free to use. |
| ez-med-focus-dustyrose.webp | Original portrait generated for NowssB (Grok Bot image generation, Nov 12 2026); photoreal East Asian woman, 30s, dusty rose linen top, seated in meditation, eyes closed, soft white studio. Resized to 720×960 WebP. | Focus today portrait for the **dusty rose** palette on Profile "Your practice mind". No third-party source; free to use. |
| ez-med-focus-slateblue.webp | Original portrait generated for NowssB (Grok Bot image generation, Nov 12 2026); photoreal Black man, 40s, slate blue linen shirt, seated in meditation, eyes closed, soft white studio. Resized to 720×960 WebP. | Focus today portrait for the **slate blue** palette on Profile "Your practice mind". No third-party source; free to use. |
| ez-med-focus-terracotta.webp | Original portrait generated for NowssB (Grok Bot image generation, Nov 12 2026); photoreal South Asian woman, 20s, terracotta linen top, seated in meditation, eyes closed, soft white studio. Resized to 720×960 WebP. | Focus today portrait for the **terracotta** palette on Profile "Your practice mind". No third-party source; free to use. |
| ez-med-focus-lavender.webp | Original portrait generated for NowssB (Grok Bot image generation, Nov 12 2026); photoreal woman, 60s, silver hair, lavender knit top, seated in meditation, eyes closed, soft white studio. Resized to 720×960 WebP. | Focus today portrait for the **lavender** palette on Profile "Your practice mind". No third-party source; free to use. |
| ez-med-focus-teal.webp | Original portrait generated for NowssB (Grok Bot image generation, Nov 12 2026); photoreal Southeast Asian woman, 20s, teal linen top, seated in meditation, eyes closed, soft white studio. Resized to 720×960 WebP. | Focus today portrait for the **teal** palette on Profile "Your practice mind". No third-party source; free to use. |
| ez-med-focus-sand.webp | Original portrait generated for NowssB (Grok Bot image generation, Nov 12 2026); photoreal man, 50s, salt-and-pepper beard, sand linen shirt, seated in meditation, eyes closed, soft white studio. Resized to 720×960 WebP. | Focus today portrait for the **sand** palette on Profile "Your practice mind". No third-party source; free to use. |
| ez-med-focus-plum.webp | Original portrait generated for NowssB (Grok Bot image generation, Nov 12 2026); photoreal Black woman, 30s, plum linen top, seated in meditation, eyes closed, soft white studio. Resized to 720×960 WebP. | Focus today portrait for the **plum** palette on Profile "Your practice mind". No third-party source; free to use. |
| ez-med-focus-olive.webp | Original portrait generated for NowssB (Grok Bot image generation, Nov 12 2026); photoreal Japanese man, 20s, olive shirt, seated in meditation, eyes closed, soft white studio. Resized to 720×960 WebP. | Focus today portrait for the **olive** palette on Profile "Your practice mind". No third-party source; free to use. |
| ez-med-focus-rust.webp | Original portrait generated for NowssB (Grok Bot image generation, Nov 12 2026); photoreal older man, 60s, white hair, rust linen shirt, seated in meditation, eyes closed, soft white studio. Resized to 720×960 WebP. | Focus today portrait for the **rust** palette on Profile "Your practice mind". No third-party source; free to use. |
| ez-med-focus-ocean.webp | Original portrait generated for NowssB (Grok Bot image generation, Nov 12 2026); photoreal Scandinavian man, 30s, ocean blue linen shirt, seated in meditation, eyes closed, soft white studio. Resized to 720×960 WebP. | Focus today portrait for the **ocean** palette on Profile "Your practice mind". No third-party source; free to use. |
| ez-med-focus-wine.webp | Original portrait generated for NowssB (Grok Bot image generation, Nov 12 2026); photoreal woman, 40s, dark brown hair, wine linen top, seated in meditation, eyes closed, soft white studio. Resized to 720×960 WebP. | Focus today portrait for the **wine** palette on Profile "Your practice mind". No third-party source; free to use. |

Used by the Editeaze-style cards (`lib/widgets/editeaze.dart`). `ez-med-*` are used by the Profile "Your practice mind" section; `ez-med-focus*.webp` (one distinct person per palette, 12 in total, mapped in `kMindPalettes`) are used only there and change with the palette on each open.

## Home hero (assets/home/hc/) — Pexels License, colour-graded, cut-outs made in-house
- hc-a-breath — Ivan S, https://www.pexels.com/photo/6648599/
- hc-c-word — KATRIN BOLOVTSOVA, https://www.pexels.com/photo/7113566/
- hc-b-sound — Jan Kopřiva, https://www.pexels.com/photo/6593243/
- hc-b-sleep — RAVI LAGES, https://www.pexels.com/photo/6308172/
- hc-f-heal — https://www.pexels.com/photo/3822906/ (Pexels License; replaces hc-b-heal, whose source cropped the head)

## Meditation cut-outs (assets/meditation/) — CC0
| File | Source | Use |
|---|---|---|
| `meditation/meditation-morning.webp` | "Thai woman meditating" by Kochphon (Honey) Onshawee, Wikimedia Commons `File:Thai_woman_meditating.jpg` (from Pixabay 481902), CC0 1.0 | Background removed (cut-out). Ritual card MORNING model (Ribon Oct 27) |
| `meditation/meditation-evening.webp` | rawpixel 5912948 "Free woman doing yoga pose", https://www.rawpixel.com/image/5912948, CC0 1.0 | Cut-out. Ritual card EVENING model |
| `meditation/meditation-seated.webp` | StockSnap AYWO7QN7K7 by Matthew Henry, https://stocksnap.io/photo/people-woman-AYWO7QN7K7, CC0 1.0 | Cropped cut-out. Poster Trending hero |
| `meditation/meditation-stone-stack.webp` | rawpixel 6030800 "Balancing rock piles", https://www.rawpixel.com/image/6030800, CC0 1.0 | Cut-out. Poster Orbit centre |
| `meditation/meditation-singing-bowl.webp` | rawpixel 5925218 "Free singing bowl set", https://www.rawpixel.com/image/5925218, CC0 1.0 | Cut-out. Poster Signature hero |
| `meditation/meditation-stones-wave.webp` | rawpixel 6029827 "Stone stacked, zen mode", https://www.rawpixel.com/image/6029827, CC0 1.0 | Cut-out. Drop Studio featured drop |
| `meditation/meditation-bowls-pair.webp` | rawpixel 5912429 "Free standing bell image", https://www.rawpixel.com/image/5912429, CC0 1.0 | Cut-out. Drop Studio word deck |
| `meditation/meditation-lotus.webp` | StockSnap VC8IOCGVII "Lotus Flower", https://stocksnap.io/photo/lotus-flower-VC8IOCGVII, CC0 1.0 | Cut-out. Drop Studio word deck |
| `meditation/meditation-candle.webp` | rawpixel 5963227, https://www.rawpixel.com/image/5963227, CC0 1.0 | Cut-out. Enter-curve stage subject |
| `meditation/meditation-cairn.webp` | rawpixel 5902834 "Stacked wellness zen stones", https://www.rawpixel.com/image/5902834, CC0 1.0 | Cut-out. Hero-curve stage subject |
- rs-candle — Pexels (free licence), https://www.pexels.com/photo/3822622/ — Offers & earning image and ref-style sections
- Ribon 10-27: the Cleopatra / Egyptian / red-haired art files (banners/promo/split-*-{egyptian,red}*.png, banners/course-cleo-{a,b}.jpg, banners/brand-cleo*.png) now hold the meditation photos above (hc-*, rs-candle); same Pexels credits.

## Normal-home ref sections (assets/home/ref/) — Pexels License (free), resized to 480px webp
- ref-1 — https://www.pexels.com/photo/1051838/
- ref-2 — https://www.pexels.com/photo/3822864/
- ref-3 — https://www.pexels.com/photo/3772612/
- ref-4 — https://www.pexels.com/photo/3820380/
- ref-5 — https://www.pexels.com/photo/3822583/
- ref-6 — https://www.pexels.com/photo/1029604/
- ref-7 — https://www.pexels.com/photo/4057839/
- ref-8 — https://www.pexels.com/photo/4325484/
- ref-9 — https://www.pexels.com/photo/6787202/
- hc-d-breath — https://www.pexels.com/photo/3094215/ (Pexels License)
- hc-d-sound — https://www.pexels.com/photo/4056535/ (Pexels License)
- hc-d-sleep — https://www.pexels.com/photo/6698513/ (Pexels License)
- hc-e-word — https://www.pexels.com/photo/4040567/ (Pexels License)

## B043/B044 replacements (Nov 2, 2026) — original art generated in-house for NowssB (no third-party source, free to use)
Generated with Grok Bot image generation; white background removed in-house.
| File | Picture | Replaces |
|---|---|---|
| `banners/promo/split-blonde-lotus.png` | Woman in linen, lotus pose, mudra (cut-out) | Egyptian/Cleopatra cut-out (was byte-identical to pose-01) |
| `banners/promo/pose-01.png` | Older man in saffron kurta, seated namaste (cut-out) | Same Cleopatra cut-out |
| `banners/promo/split-robot-lotus.png` | Woman kneeling on sage cushion (cut-out) | Copy of pose-05 |
| `banners/promo/split-robot-lookback.png` | Man in tree pose, hands overhead (cut-out) | Copy of pose-04 |
| `banners/earn/hands-dark.webp` | Man, arms raised in breath, violet on black | Mirrored/recoloured hands-light |
| `banners/earn/sit-dark.webp` | Woman seated in spotlight on black | Recoloured red-haired sit-light |
| `banners/earn/sit-light.webp` | Man in white linen seated, white background | Red-haired figure |
| `banners/promo/split-red-lotus.png` | Older woman with silver hair, lotus pose (cut-out) | Red-haired figure |
| `banners/promo/split-red-hair-blazer.png` | Man in mustard blazer, hand-on-heart breathing (cut-out) | Red-haired figure |
| `gifts/coupon-hero.webp` | Man in navy turban meditating with a golden coupon, on black | Red-haired woman (Zen "In the spotlight / Coupons") |

Earn backs and coupon hero now WebP (q80); cut-outs palette-compressed PNG (<200 KB each).

### Red-hair / Cleopatra sweep 3 (in-house generated art, free to use; each figure distinct)

| File | New figure | Replaced |
|---|---|---|
| `footer/tab-breathe-new-noise.webp` | Bald bearded South Asian man, saffron kurta, on yellow ("NEW NOISE") | Red-haired woman |
| `banners/promo/pose-02.webp` | Elderly Black woman, grey afro, teal linen, lotus (cut-out) | Red-haired woman ("A word for the body now") |
| `banners/promo/pose-06.webp` | Korean man, grey hoodie, kneeling, prayer hands (cut-out) | Red-haired woman |
| `banners/promo/split-blonde-blazer.webp` | Latina woman, black braid, olive linen, arms overhead (cut-out) | Red-haired woman |
| `banners/stories/prana.webp` | Ethiopian man in white linen, on black | Red-haired woman |
| `banners/stories/soma.webp` | Japanese woman, black bob, navy wrap | Cleopatra figure |
| `footer/tab-ancient-calm-new-sound.webp` | Tibetan monk on pink | Cleopatra figure |
| `footer/tab-find-your-frequency.webp` (+ root `file_…ad2f6542de.webp`) | Polynesian man, top bun, on red | Red-haired woman |
| `gifts/coupon-banner.webp` | Grey-bearded man holding coupons | Red-haired woman |
| `hero-curve/cleopatra.webp` (root) | Black woman, shaved head, purple robe, seated (cut-out) | Cleopatra figure |
| `player/guide/03.webp` | Brazilian man, curly hair, floating lotus | Red-haired woman |
| `store/signature-portrait.jpg` | Older South Indian man, salt-and-pepper hair, black kurta | Red-haired woman |
| `banners/course-bubble.jpg` | Young woman, curly black hair, white linen | Red-haired woman |
| `banners/programs/bonus.webp` | Pakistani bearded man, purple kurta | Cleopatra figure |
| `banners/programs/gift.webp` | Chinese grandmother, silver bun, black jacket | Red-haired woman |
| root `file_…674c…79f.webp` | Andean woman, black braids, woven poncho | Red-haired woman |
| root `file_…acd4…257.webp` | Malaysian man, purple baju melayu | Cleopatra figure |
| root `subscription/tier-{bag,nile,sun}-{back,front}.png` | Synced to the clean flutter_app versions | Red-haired / Cleopatra figures |

## Sweep 4 – dedupe blonde / text fixes (Nov 2026)

All images below are original AI-generated artwork made for NowssB (Grok Bot image generation, free to use); tagline-only edits re-typeset in Inter (SIL OFL) and NATURAL/ORIGIN in Oswald (SIL OFL).

| File | Change |
|---|---|
| flutter_app/assets/subscription/tier-sun-front.webp | new distinct meditation figure (gen f11fc68f) |
| assets/subscription/tier-sun-front.webp | new distinct meditation figure (gen f11fc68f) |
| flutter_app/assets/banners/programs/bonus.webp | new distinct meditation figure (gen 47809ad7) |
| flutter_app/assets/gifts/coupon-banner.webp | new distinct meditation figure (gen 7fca5658) |
| file_00000000674c820889c49845ef98b79f.webp | new distinct meditation figure (gen 4f3cf888) |
| flutter_app/assets/banners/banner-gold.webp | new distinct meditation figure (gen 2cabe3f4) |
| flutter_app/assets/banners/banner-sit.webp | new distinct meditation figure (gen cd6541f6) |
| flutter_app/assets/banners/banner-store.webp | new distinct meditation figure (gen e5f63937) |
| flutter_app/assets/banners/earn/bag-blonde.jpg | new distinct meditation figure (gen a96949e9) |
| flutter_app/assets/banners/earn/hands-light.webp | new distinct meditation figure (gen d9758618) |
| flutter_app/assets/banners/earn/hands-raise.webp | new distinct meditation figure (gen 9d32c7bf) |
| flutter_app/assets/banners/programs/earn.webp | new distinct meditation figure (gen c68e58b1) |
| flutter_app/assets/banners/promo/pose-04.webp | new distinct meditation figure (gen ddcc58e8) |
| flutter_app/assets/banners/promo/pose-05.webp | new distinct meditation figure (gen e54ff8f0) |
| flutter_app/assets/banners/stories/pitta.webp | new distinct meditation figure (gen c4ab3feb) |
| flutter_app/assets/footer/tab-calm-new-loud.webp | new distinct meditation figure (gen 209de98e) |
| flutter_app/assets/footer/tab-still-mind-still-style.webp | new distinct meditation figure (gen 3fddd0cc) |
| flutter_app/assets/gifts/gift-hero.webp | new distinct meditation figure (gen 75cb876b) |
| flutter_app/assets/hero-curve/tab-stool.webp | new distinct meditation figure (gen e751022b) |
| flutter_app/assets/player/intro/02.webp | new distinct meditation figure (gen 5c41bc21) |
| flutter_app/assets/player/intro/03.webp | new distinct meditation figure (gen 866db098) |
| flutter_app/assets/player/intro/07.webp | new distinct meditation figure (gen a1f7835e) |
| flutter_app/assets/player/guide/06.webp | new distinct meditation figure (gen 622adcac) |
| flutter_app/assets/player/guide/08.webp | new distinct meditation figure (gen 0b97b61e) |
| flutter_app/assets/login/login-neon.webp | new distinct meditation figure (gen 9ec8b3d1) |
| flutter_app/assets/notifications/hands-offer.webp | new distinct meditation figure (gen 7f3a6c18) |
| flutter_app/assets/routine/positive-self-talk.webp | new distinct meditation figure (gen 0a5c0aca) |
| flutter_app/assets/routine/quiet-within.webp | new distinct meditation figure (gen eea04887) |
| flutter_app/assets/routine/softer-voice.webp | new distinct meditation figure (gen 4f6f1da9) |
| flutter_app/assets/routine/stillness.webp | new distinct meditation figure (gen ce766410) |
| flutter_app/assets/routine/trusting-the-breath.webp | new distinct meditation figure (gen f9bcc1a3) |
| flutter_app/assets/routine/your-body-knows.webp | new distinct meditation figure (gen a57105bf) |
| file_00000000acd48211be9d4c5ef0f99257.webp | composited: Oswald headline above figure (no overlap) |
| flutter_app/assets/store/collections/cosmos.webp | new distinct meditation figure (gen e47f77ed) |
| flutter_app/assets/store/collections/mythical.webp | new distinct meditation figure (gen 141b656c) |
| flutter_app/assets/store/collections/nature.webp | new distinct meditation figure (gen a7cc1c7e) |
| flutter_app/assets/store/collections/peace.webp | new distinct meditation figure (gen 40aa9654) |
| file_00000000813081f594f7597ac46978d6.webp | italic tagline repainted in plain Inter |
| file_00000000b77c82119c4127cc603420a8.webp | italic tagline repainted in plain Inter |
| file_00000000b56c820aade81ceee1d06ccf.webp | italic tagline repainted in plain Inter |
| file_000000005f8881f48b6867d03c79a021.webp | italic tagline repainted in plain Inter |
| flutter_app/assets/footer/tab-ancient-calm-new-sound.webp | italic tagline repainted in plain Inter |
| flutter_app/assets/footer/tab-breathe-new-noise.webp | italic tagline repainted in plain Inter |
| flutter_app/assets/footer/tab-find-your-frequency.webp | italic tagline repainted in plain Inter |
| file_00000000500081f4924f93ad2f6542de.webp | italic tagline repainted in plain Inter |
| flutter_app/assets/footer/tab-sound-of-stillness.webp | italic tagline repainted in plain Inter |
| assets/gifts/coupon-banner.webp | garbled 'Moanit' earcup logo removed (local retouch) |


_Nov 3 2026: the flutter_app copies of hero-curve, flip_brand, login cards and profile/rails/avatar_a were restored to their Oct 21 versions, so their Nov 2 replacement rows were removed. Root `file_…` webp edits noted above still apply to the root assets._

## Sound-healing section photos (Nov 3, home/sh/) — real photos, warm cinematic grade, ~1600px webp
- sh-bowl-hands — Anastasia Shuraeva, Pexels (Pexels licence), https://www.pexels.com/photo/a-person-playing-a-singing-bowl-6013481/ — Normal home "Offers and earning / Words that carry meaning" card

## Store promo stills (Nov 7–8, banners/promo/) — added with the store-banner / programmes-row rebuilds

Committed as "new stills" in 4a1523ef (drift-*, slash-*), cc8d6acc (quiet-*), d36a8bea (prog-*), and 962d3e25 (rail-*). No photographer, Pexels/Unsplash URL, or generation id appears in those commit messages, nearby notes, or `/workspace/ribon-nov3b`. Photographer not invented.

| File | Source | Notes |
|---|---|---|
| `banners/promo/drift-book.webp` | source unverified | Store drift / fresh-drop still (4a1523ef) |
| `banners/promo/drift-ear.webp` | source unverified | Store drift / fresh-drop still (4a1523ef) |
| `banners/promo/drift-prism.webp` | source unverified | Store drift / fresh-drop still (4a1523ef) |
| `banners/promo/drift-seal.webp` | source unverified | Store drift / fresh-drop still (4a1523ef) |
| `banners/promo/quiet-linen.webp` | source unverified | Store quiet promo card (cc8d6acc) |
| `banners/promo/quiet-mist.webp` | source unverified | Store quiet promo card (cc8d6acc) |
| `banners/promo/quiet-room.webp` | source unverified | Store quiet full-bleed room (cc8d6acc) |
| `banners/promo/quiet-stone.webp` | source unverified | Store quiet promo card (cc8d6acc) |
| `banners/promo/quiet-water.webp` | source unverified | Store quiet promo card (cc8d6acc) |
| `banners/promo/slash-arch.webp` | source unverified | Store slash full-bleed banner (4a1523ef) |
| `banners/promo/slash-rings.webp` | source unverified | Store slash full-bleed banner (4a1523ef) |
| `banners/promo/prog-bowl.webp` | source unverified | Programmes / fashion-home banner (d36a8bea) |
| `banners/promo/prog-letter.webp` | source unverified | Programmes / fashion-home banner (d36a8bea) |
| `banners/promo/prog-sill.webp` | source unverified | Programmes / fashion-home banner (d36a8bea) |
| `banners/promo/rail-folio.webp` | source unverified | Your programmes rail card (962d3e25) |
| `banners/promo/rail-stones.webp` | source unverified | Your programmes rail card (962d3e25) |
| `banners/promo/rail-well.webp` | source unverified | Your programmes rail card (962d3e25) |

## Your path / NowssB Earn card thumbs (Nov 17, banners/promo/earn-*)

Four new 1024px square stills for the Reference, Earning, Coins and Bonuses rows on the Zen home "Your path / NowssB Earn" card (and the same three programme banners used off the normal home). Layout, text and styling of the card were not changed. The previous letter / window-sill / bowl / stone-circle pictures stay in the folder because other rails still use some of them.

| File | Source | Notes |
|---|---|---|
| `banners/promo/earn-reference.webp` | Original still generated for NowssB (Grok Bot image generation, Nov 17 2026); black-background phone sharing a link, no typography. Saved as 1024px WebP. | Reference row ("Your links"). No third-party source; free to use. |
| `banners/promo/earn-earning.webp` | Original still generated for NowssB (Grok Bot image generation, Nov 17 2026); open black leather wallet with a gold card, no typography. Saved as 1024px WebP. | Earning row ("What you have earned"). No third-party source; free to use. |
| `banners/promo/earn-coins.webp` | Composite of the official NowssB coin (`icons/nwsb-coin.webp`) on a black plate; the real coin was not redrawn. Saved as 1024px WebP, Nov 17 2026. | Coins row ("Earned today"). Official NowssB coin asset already used on the Coins page. |
| `banners/promo/earn-bonuses.webp` | Original still generated for NowssB (Grok Bot image generation, Nov 17 2026); black gift box slightly open with a gold ribbon and gold key, no typography. Saved as 1024px WebP. | Bonuses row ("Targets and rewards"). No third-party source; free to use. |

## NowssB Earn row (Nov 11, rails/subj-*)

Four stills that were already bundled in `assets/rails/` (in the repo since the Oct 19 flutter_app baseline, 1dcf1918) and were not used anywhere in the app until now. Their source is not recorded in the repo, so none is invented here. They carry no people.

| File | Source | Notes |
|---|---|---|
| `rails/subj-dawn.jpg` | source unverified | NowssB Earn row, Earn card (`lib/widgets/earn_now_section.dart`) |
| `rails/subj-harmony.jpg` | source unverified | NowssB Earn row, Reference card |
| `rails/subj-moon.jpg` | source unverified | NowssB Earn row, Coins card |
| `rails/subj-grace.jpg` | source unverified | NowssB Earn row, Zen Plus card |

## Normal-home preview portraits (Nov 7–8, home/dl/preview-*)

| File | Source | Notes |
|---|---|---|
| `home/dl/preview-session.webp` | Supplied by Ribon Patil (NowssB owner) — dotted-profile style reference | 9fa1581b ("the dotted profile"). Matches Ribon style-ref `styleref/01M6HSQBQ81K3CC0S72BYNA30B.png` on the box (webp re-encode of the same portrait). |
| `home/dl/preview-woman.webp` | Supplied by Ribon Patil (NowssB owner) — dotted-profile style reference | e9aec26a. Same portrait as preview-session / Ribon style-ref above (webp re-encode). |
| `home/dl/preview-word.webp` | source unverified | 9fa1581b ("a different person on terracotta"). No photographer, stock URL, or generation id in commit messages or box notes. |

## Home hour poster (`home/hour-ananda.webp`)

Added in 301edcf1 (concept r27, 27 Oct 2026). Searched git history, commit messages, and box notes: no photographer, stock URL, or generation id is recorded, so none is invented here.

| File | Source | Notes |
|---|---|---|
| `home/hour-ananda.webp` | source unverified | Hour poster used in Sound Library glass tiles (`lib/widgets/sound_glass.dart`). An identical copy is at `doors/hour-ananda.webp`. |

## Normal-home cards rebuild — `assets/home/hx/`, `assets/home/nm-sound-eq.json` (Nov 11, 2026)

| Asset | Source | Licence / notes |
|---|---|---|
| `ebooks/ebooks-headphones.jpg` (reused) | Existing NowssB eBook art, already bundled for the Ebooks store | NowssB's own art. Normal-home eBooks card jacket for The Shabdapathy Codex (Nov 17, 2026; the three stand-in jackets were removed) |
| `home/hx/offers-bowl.webp` | Photo: [White shopping bag with striped tissue paper on a black background](https://www.pexels.com/photo/5556278/) by Leeloo The First, [Pexels License](https://www.pexels.com/license/) (free to use and modify; credited anyway). Mirrored, cropped to 1.8:1, with the NowssB / MEANING STORE wordmark printed flat on the bag in-house (Anton, OFL) | Meaning Store offers card (Nov 17, 2026) |
| `home/hx/sound-feature.webp` | Photo: [Man in sunglasses putting on headphones, black and white](https://www.pexels.com/photo/6090887/) by Tima Miroshnichenko, [Pexels License](https://www.pexels.com/license/) (free to use and modify; credited anyway). Cropped to 1.9:1, light contrast lift | Sound Library card (Nov 17, 2026) |
| `home/nm-sound-eq.json` | "Sound Equalizer Bars - Music" by Creator Mahesh, LottieFiles — https://lottiefiles.com/free-animation/sound-equalizer-bars-music-QF5HEZf3gR | [Lottie Simple License](https://lottiefiles.com/page/license) (free, commercial use allowed). Unzipped from the free `.lottie` download and recoloured (blue → near-black, yellow → NowssB gold); shapes and timing untouched. Plays only while the player is playing |

## Subscription plan cards — `assets/subscription/` (restored 21 Sep 2026 art)

All eight plan pictures (`tier-blazer/sun/bag/nile` front and back) were restored byte-for-byte from commit `db31d51a` (21 Sep 2026, 21:13 IST), the last commit on that day. These are the original fashion-portrait cards: blonde woman in a purple NowssB blazer (Free), red-haired woman with headphones (Resonance), dark-haired woman in a black blazer with a NowssB bag (Frequency), and a woman in Egyptian-style jewellery (Frequency X). Each has a white-background front and a black-background back. No recorded third-party source in earlier credits.

## Zen Plus reel — `assets/video/zp-*.mp4` and `zp-*-poster.webp` (Nov 12, 2026)

Five people, each a still made with the Grok Bot image tool and then brought to life with its image-to-video tool (6 s, slow orbit, pulsing golden node mesh), in the style of the owner's reference clip. All are fictional, AI-generated people. Re-encoded 720x960, H.264, muted, CRF 25, faststart; the poster is each clip's first frame. Original work for NowssB; no third-party source.

| Clip | Person |
|---|---|
| `zp-man-black` | older Black man, grey beard |
| `zp-man-asian` | young East Asian man |
| `zp-woman-indian` | South Asian woman, low bun |
| `zp-woman-silver` | older woman, silver crop |
| `zp-man-latino` | Latino man, wavy hair and stubble |

The small rail thumbnails `assets/home/hx/zpt-*.webp` are crops of frames from these same clips.

## NowssB Plus intro — `assets/fashion/nowssb-plus-intro.webp` and `fp-intro.webp` (Nov 16, 2026)

The intro poster is the existing Fashion-letter still, edited with the Grok Bot image tool so the 3D quilted letters spell NOWSSB instead of FASHION. The woman, suit, neon plus, rings and floor are the same composition. `nowssb-plus-intro.webp` is a tall 1080×2340 (9:19.5) full-bleed version for the intro page; `fp-intro.webp` is the same artwork at 941×1672 (9:16) for the start-art still and the mode switch crop. Original work for NowssB; no third-party source.


## Drop Studio door previews — `assets/drop_studio/` (Nov 17, 2026)

Prism face art for the three "Make this home yours" doors on Drop Studio. Original stills generated with the Grok Bot image tool. Black backgrounds, subtle gold accent, no text. These are preview art only; they do not replace the user-selectable Fashion Plus backgrounds or start-art stills.

| File | Subject |
|---|---|
| `door-background.webp` | Phone with a dark home-screen backdrop being swapped (gold-lit panel sliding over a darker one) |
| `door-start-art.webp` | Phone showing the app opening art: white over-ear headphones with a gold accent |
| `door-access.webp` | Antique gold key beside a folded black pass |

## Footer posters (assets/footer/tab-*.png/.webp) and the word-of-the-hour card — real photographs (Nov 18)

These replace the earlier generated footer posters and the card's diamond still. Every photo is under the [Pexels licence](https://www.pexels.com/license/) (free to use, modification allowed, no attribution required; credited anyway). The people were cut out in-house (BiRefNet) and set on a solid colour with Anton type. Each photo is used once in the app.

| File | Photo | Photographer |
|---|---|---|
| `footer/tab-sound-of-stillness` | [Woman in yellow turtleneck with white headphones](https://www.pexels.com/photo/3769019/) | Andrea Piacquadio |
| `footer/tab-breathe-new-noise` | [Man wearing white wireless headphones](https://www.pexels.com/photo/3394667/) | Sound On |
| `footer/tab-calm-new-loud` | [Woman in grey sweatshirt wearing headphones](https://www.pexels.com/photo/3756961/) | Sound On |
| `footer/tab-find-your-frequency` | [Woman in lotus position meditating](https://www.pexels.com/photo/7596969/) | Pavel Danilyuk |
| `footer/tab-still-mind-still-style` | [Elderly man in a prayer pose](https://www.pexels.com/photo/7500651/) | Mikhail Nilov |
| `footer/tab-ancient-calm-new-sound` | [Man wearing white clothes in a yoga pose](https://www.pexels.com/photo/9271208/) | Ajan Yogi |
| `home/word-hour-listen.webp` (word-of-the-hour card) | [Man listening to music in wireless headphones](https://www.pexels.com/photo/7241365/) | Eren Li |

Banner cut-outs `banners/promo/split-robot-lookback.png` and `banners/promo/pose-02.png` were re-cut from the same figures with a soft alpha edge (BiRefNet matte, black fringe removed); the figures are unchanged.

`video/quote-wave.mp4` (Today's Quote pop-up): re-made from the 1280×720, 6.5 Mbps original film. The wave is only 636×420 inside that film, so it is now upscaled 2× with Real-ESRGAN (realesr-general-x4v3, BSD-3-Clause) to 1272×840 and encoded H.264 High at 2.4 Mbps, instead of the 1.1 Mbps 636×420 copy that phones had to stretch ~1.7×.

## Profile tab card renders — `assets/profile/tabs/` (Nov 18, 2026)

Four 720px square stills for the Profile tab card (Coins, Cart, Wishlist, Order history), first added in `763b854b`. The coins render was rebuilt in this commit so it uses only the official NowssB coin, the same way `banners/promo/earn-coins.webp` does.

| File | Source | Notes |
|---|---|---|
| `profile/tabs/coins.webp` | Composite of the official NowssB coin (`icons/nwsb-coin.webp`) on a black plate, built with Python PIL (LANCZOS resize, 720×720 WebP, quality 82). The real coin was not redrawn or AI-generated. Rebuilt Nov 18 2026 after review of `763b854b`, matching the method recorded for `banners/promo/earn-coins.webp` (`e62ae9cc`, Nov 17 2026). | Coins tab ("NowssB coins"). Official NowssB coin asset already used on the Coins page. |
| `profile/tabs/cart.webp` | First added in `763b854b` (Nov 18 2026) as a 720px square still for the Profile Cart tab card. No generation script, prompt, or third-party source is recorded in the repo or in git history. | Cart tab ("Your bag"). Source unverified; no outside licence is claimed. |
| `profile/tabs/wishlist.webp` | First added in `763b854b` (Nov 18 2026) as a 720px square still for the Profile Wishlist tab card. No generation script, prompt, or third-party source is recorded in the repo or in git history. | Wishlist tab ("Saved"). Source unverified; no outside licence is claimed. |
| `profile/tabs/orders.webp` | First added in `763b854b` (Nov 18 2026) as a 720px square still for the Profile Order history tab card. No generation script, prompt, or third-party source is recorded in the repo or in git history. | Orders tab ("Purchases"). Source unverified; no outside licence is claimed. |

## Store word photographs — `assets/word_photos/` (Nov 23, 2026)

One photograph per Store word / meaning page, chosen so it shows what the word means. Every photo is from [Pexels](https://www.pexels.com) under the [Pexels licence](https://www.pexels.com/license/) (free to use, modification allowed, no attribution required; credited anyway). Each is centre-cropped to 720×900 and saved as WebP. No photo is used twice, none is AI-generated art, and none is a Sound Library collection banner.

| File | Photo | Photographer |
|---|---|---|
| `word_photos/abyss.webp` | [Underwater Bubbles Floating in Deep Ocean](https://www.pexels.com/photo/39726976/) | Ludvig Hedenborg |
| `word_photos/alba.webp` | [Beautiful Sunrise over Misty Meadow](https://www.pexels.com/photo/31544471/) | Mohamed B. |
| `word_photos/america.webp` | [Stunning Landscape of Monument Valley, Arizona](https://www.pexels.com/photo/35119364/) | Chiara Salvi |
| `word_photos/ramram.webp` | [Clay Diya with Flame and Oil in Traditional Setting](https://www.pexels.com/photo/30425298/) | Rajesh S Balouria |
| `word_photos/apex.webp` | [Green Trees on Mountain Beside a Snow Capped Mountain](https://www.pexels.com/photo/11831246/) | Roman |
| `word_photos/archer.webp` | [Man Traning Archery](https://www.pexels.com/photo/16561360/) | Reymond Maliberan |
| `word_photos/ash.webp` | [Black Ash on the Ground near the Volcano](https://www.pexels.com/photo/11139845/) | Celine J. |
| `word_photos/aura.webp` | [Vibrant Abstract Light Swirls in Motion](https://www.pexels.com/photo/29523871/) | Landiva  Weber |
| `word_photos/axiom.webp` | [Vintage Chalkboard with Protractor in Kaliningrad Classroom](https://www.pexels.com/photo/37358615/) | Alexander Popadin |
| `word_photos/belief.webp` | [Lighthouse Under Milky Way Night Sky Landscape](https://www.pexels.com/photo/35109032/) | Horacio  Lander |
| `word_photos/birth.webp` | [Parent Finger and Baby Hand](https://www.pexels.com/photo/19314748/) | Jonathan Borba |
| `word_photos/blade.webp` | [Closeup Photo of Black Hilt and Brown Sword](https://www.pexels.com/photo/1383766/) | Susanne Jutzeler, suju-foto |
| `word_photos/blank.webp` | [White Paper On Colored Papers](https://www.pexels.com/photo/8166563/) | Daria Liudnaya |
| `word_photos/blessing.webp` | [Soil with Growth in Hands](https://www.pexels.com/photo/15678267/) | Ponnappa Ganesh |
| `word_photos/blood.webp` | [Person Holding A White Diabetes Awareness Ribbon With Decorated Blood Drop](https://www.pexels.com/photo/6823411/) | Artem Podrez |
| `word_photos/bloom.webp` | [Close-up of White and Pink Petunias](https://www.pexels.com/photo/26939122/) | Efrem  Efre |
| `word_photos/body.webp` | [Balé](https://www.pexels.com/photo/27730237/) | Jean Gc |
| `word_photos/breath.webp` | [Serene Sunrise Over Misty Pine Forest](https://www.pexels.com/photo/29342747/) | ᛟᛞᚨᛚᚹ ᚨᚱᚲᛟᚾᛊᚲᛁ |
| `word_photos/breathe.webp` | [Woman in Blue Tank Top](https://www.pexels.com/photo/3822163/) | Elina Fairytale |
| `word_photos/brother.webp` | [Portrait of Brothers](https://www.pexels.com/photo/16229169/) | samimibirfotografci |
| `word_photos/calm.webp` | [Tree Trunk on Lake under Cloud](https://www.pexels.com/photo/23511043/) | Tomáš Malík |
| `word_photos/cardinal.webp` | [Cardinal Birds in Winter](https://www.pexels.com/photo/20004652/) | Nicki Dick |
| `word_photos/child.webp` | [Child Playing with Toys](https://www.pexels.com/photo/12788664/) | Mizuno K |
| `word_photos/cipher.webp` | [Close-up of Padlock with Code](https://www.pexels.com/photo/5192037/) | Modun Studio |
| `word_photos/clarity.webp` | [Shallow Water Surface](https://www.pexels.com/photo/9401949/) | Alice Castro |
| `word_photos/clean.webp` | [Desk Area and Cleaning Robot on Floor](https://www.pexels.com/photo/10567507/) | Ron Lach |
| `word_photos/cliff.webp` | [Cliff, Sea and Clear Sky Landscape](https://www.pexels.com/photo/4616317/) | Denis Larose |
| `word_photos/cosmos.webp` | [The milky way over the hills of the desert](https://www.pexels.com/photo/27771787/) | Zeynep Sude  Emek |
| `word_photos/crown.webp` | [Close-Up of an Ornate Royal Crown on Display](https://www.pexels.com/photo/32937228/) | Regan Dsouza |
| `word_photos/crystal.webp` | [Vibrant Raw Amethyst Stones on White Background](https://www.pexels.com/photo/37964714/) | Mr.  Pugo |
| `word_photos/dark.webp` | [Green Tree Painting](https://www.pexels.com/photo/1717214/) | Egor Kamelev |
| `word_photos/dawn.webp` | [Silhouette of Mountains Under the Blue Sky](https://www.pexels.com/photo/10770234/) | Matteo Milan |
| `word_photos/death.webp` | [Crisp Autumn Leaves in Close-up](https://www.pexels.com/photo/28806272/) | Dmitry Demidov |
| `word_photos/depth.webp` | [Serene Underwater Ocean Depths Exploration](https://www.pexels.com/photo/39726974/) | Ludvig Hedenborg |
| `word_photos/desert.webp` | [Golden Sand Dunes in Riyadh Desert Landscape](https://www.pexels.com/photo/31364749/) | Æmyr Sahli |
| `word_photos/destiny.webp` | [Fog in Woods](https://www.pexels.com/photo/10124560/) | Kris Møklebust |
| `word_photos/divine.webp` | [Gothic Cathedral Interior with Sunlight Rays](https://www.pexels.com/photo/30867433/) | Osviel Rodriguez Valdés |
| `word_photos/dream.webp` | [White Clouds and Blue Sky](https://www.pexels.com/photo/12810820/) | Deniss Bojanini |
| `word_photos/dusk.webp` | [Skyscrapers at Dawn](https://www.pexels.com/photo/20994709/) | Yuriko Salazar Luna |
| `word_photos/dust.webp` | [Woman Walking in a Desert during a Sandstorm](https://www.pexels.com/photo/9359158/) | Angelica Reyn |
| `word_photos/earth.webp` | [Hands Holding Soil in Chiapas Garden Setting](https://www.pexels.com/photo/36099357/) | Giacomo Alsarmi |
| `word_photos/eclipse.webp` | [Eclipse.](https://www.pexels.com/photo/21287103/) | Cris Ménlés |
| `word_photos/ego.webp` | [Grayscale Photo of Lion Lying on the Ground](https://www.pexels.com/photo/6241216/) | David Atkins |
| `word_photos/elder.webp` | [Portrait of an Elderly Man](https://www.pexels.com/photo/27309469/) | DΛVΞ GΛRCIΛ |
| `word_photos/energy.webp` | [Abstract close-up of vibrant orange sparks](https://www.pexels.com/photo/28589282/) | Tobi &Chris |
| `word_photos/epoch.webp` | [Close-up of Ammonite Fossil on Rock Surface](https://www.pexels.com/photo/35198998/) | SONNIE WING |
| `word_photos/eternal.webp` | [Ancient Olive Tree in Natural Habitat](https://www.pexels.com/photo/38072491/) | Christos S. |
| `word_photos/faith.webp` | [Serene Gothic Room with Stained Glass Windows](https://www.pexels.com/photo/35252663/) | Yelena from Pexels |
| `word_photos/father.webp` | [Father Walking with his Baby in the Park](https://www.pexels.com/photo/4543713/) | Elina Fairytale |
| `word_photos/fear.webp` | [A Dark Hallway of a Building](https://www.pexels.com/photo/9358725/) | Julio  Agreda |
| `word_photos/forest.webp` | [Serene Boreal Forest Pathway at Dusk](https://www.pexels.com/photo/37576022/) | Lauri Poldre |
| `word_photos/forgive.webp` | [Close-Up Shot of People Holding Hands](https://www.pexels.com/photo/6014182/) | Anastasia  Shuraeva |
| `word_photos/freedom.webp` | [Birds Flying in the Sky](https://www.pexels.com/photo/10231328/) | z f |
| `word_photos/frost.webp` | [Close up of a Branch in Winter](https://www.pexels.com/photo/15263962/) | Tuğba |
| `word_photos/gentle.webp` | [Photograph of an Ostrich Plumage](https://www.pexels.com/photo/5840692/) | kaboompics |
| `word_photos/glacier.webp` | [Abstract uneven surface of dark gray ice pieces](https://www.pexels.com/photo/7787959/) | Ivan Babydov |
| `word_photos/glory.webp` | [Gold Trophy in Close-Up Photography](https://www.pexels.com/photo/6532362/) | Nataliya Vaitkevich |
| `word_photos/glyph.webp` | [Carvings on Wall in Luxor, Egypt](https://www.pexels.com/photo/18934710/) | AXP Photography |
| `word_photos/god.webp` | [Dramatic Clouds with Sun Rays in Blue Sky](https://www.pexels.com/photo/30246552/) | Archer  Hsu |
| `word_photos/grace.webp` | [Two Swans Swimming in the Water](https://www.pexels.com/photo/26736136/) | Mohit Chanderh |
| `word_photos/harmony.webp` | [Ivory Piano Keys in Close-up View](https://www.pexels.com/photo/10222172/) | cottonbro studio |
| `word_photos/heart.webp` | [Close-up Photo of Heart Shape on Wooden Panels](https://www.pexels.com/photo/6170724/) | Erik Mclean |
| `word_photos/heaven.webp` | [Serene View of Fluffy Clouds from Above](https://www.pexels.com/photo/31904921/) | Ali |
| `word_photos/holy.webp` | [Enchanting Candlelit Temple at Night](https://www.pexels.com/photo/33890650/) | Denis Larzul |
| `word_photos/ice.webp` | [A Whiskey Glass with Ice Cubes in Macro Photography](https://www.pexels.com/photo/7254237/) | Eva Bronzini |
| `word_photos/identity.webp` | [Close up of Human Fingers](https://www.pexels.com/photo/7479535/) | Angela Roma |
| `word_photos/infinity.webp` | [Asphalt Road through Desert](https://www.pexels.com/photo/1370721/) | Emiliano Arano |
| `word_photos/ivory.webp` | [Close-up of Folded Silk and Velvet Fabric](https://www.pexels.com/photo/14935628/) | Eugenia Remark |
| `word_photos/joy.webp` | [Photo of Two Kids Having Fun](https://www.pexels.com/photo/4473606/) | Ketut Subiyanto |
| `word_photos/jungle.webp` | [Tropical Plants by the Shore](https://www.pexels.com/photo/19495020/) | Gizem Çelebi |
| `word_photos/karma.webp` | [Artistic Balance with Stacked Stones Outdoors](https://www.pexels.com/photo/34279942/) | ABHIJEET  SINGH |
| `word_photos/king.webp` | [White king on middle chessboard](https://www.pexels.com/photo/4038395/) | Joseph Ruwa |
| `word_photos/lava.webp` | [Vertical Shot of Lava in a Volcano](https://www.pexels.com/photo/27245757/) | Tomáš Malík |
| `word_photos/legacy.webp` | [Books on Shelves](https://www.pexels.com/photo/13061431/) | Jonathan Borba |
| `word_photos/life.webp` | [Tiny small sprout in soft sunlight](https://www.pexels.com/photo/7501440/) | Nothing Ahead |
| `word_photos/light.webp` | [Natural Light coming from a Window](https://www.pexels.com/photo/9733643/) | Наталья Маркина |
| `word_photos/love.webp` | [Tender Touch of a Couple Outdoors](https://www.pexels.com/photo/33124439/) | Alexander Mass |
| `word_photos/man.webp` | [A man in a shirt and jeans is looking at the camera](https://www.pexels.com/photo/28125140/) | julia yarmol |
| `word_photos/mantra.webp` | [Prayer Beads and a Silver Container](https://www.pexels.com/photo/11006282/) | Alexey Demidov |
| `word_photos/memory.webp` | [Old Photos](https://www.pexels.com/photo/3617531/) | Suzy Hazelwood |
| `word_photos/midnight.webp` | [View of the Moon in the Night Sky](https://www.pexels.com/photo/13526930/) | Dan Monteggia |
| `word_photos/mind.webp` | [Shadow of a Person Meditating](https://www.pexels.com/photo/6799850/) | cottonbro studio |
| `word_photos/moon.webp` | [Captivating Crescent Moon Against Night Sky](https://www.pexels.com/photo/30554143/) | Bejan  Adrian |
| `word_photos/mother.webp` | [Crop tattooed mother holding sleeping baby with pacifier in mouth in studio](https://www.pexels.com/photo/3845419/) | Anna Shvets |
| `word_photos/mountain.webp` | [Majestic Snow-Covered Himalayan Mountain Peak](https://www.pexels.com/photo/32261635/) | urtimud.89 |
| `word_photos/name.webp` | [Close-up of Hand Signing Legal Document Outdoors](https://www.pexels.com/photo/41000010/) | Luis Morales Torres |
| `word_photos/nebula.webp` | [Stunning View of Horsehead Nebula in Deep Space](https://www.pexels.com/photo/29214035/) | Ahmad Basem |
| `word_photos/nexus.webp` | [Numerous Wires Mounted into Patch Panel](https://www.pexels.com/photo/5087172/) | Brett Sayles |
| `word_photos/night.webp` | [Buildings in Downtown at Night](https://www.pexels.com/photo/20716167/) | Andres Idda Bianchi |
| `word_photos/noir.webp` | [A woman in a hat and vest is leaning against a wall](https://www.pexels.com/photo/27869187/) | Andy Coffie |
| `word_photos/obsidian.webp` | [Obsidian Rock on Bold Orange Background](https://www.pexels.com/photo/38178509/) | Samiran Biswas |
| `word_photos/ocean.webp` | [Aerial View of Ocean](https://www.pexels.com/photo/20250810/) | Benjamin Farren |
| `word_photos/onyx.webp` | [Natural Stone Wall Texture in Black and White](https://www.pexels.com/photo/35968856/) | Anton Stepanov |
| `word_photos/oracle.webp` | [Close Up Photo of Crystal Balls](https://www.pexels.com/photo/6634297/) | Cup of  Couple |
| `word_photos/orbit.webp` | [Long Exposure Shot Of Tower Under Starry Sky](https://www.pexels.com/photo/3892612/) | Rahul Ray |
| `word_photos/peace.webp` | [Portrait of Pigeon](https://www.pexels.com/photo/15276566/) | Ashlee Marie |
| `word_photos/pearl.webp` | [A Person in White Pearl Necklace](https://www.pexels.com/photo/6641228/) | cottonbro studio |
| `word_photos/power.webp` | [High Voltage Power Lines Against a Clear Blue Sky](https://www.pexels.com/photo/38548993/) | Doğan Alpaslan  Demir |
| `word_photos/prayer.webp` | [Elegant Statue Depicting Praying Hands](https://www.pexels.com/photo/29925962/) | Magda Ehlers |
| `word_photos/prime.webp` | [Illuminated '1st' Sign on Dark Background](https://www.pexels.com/photo/38352193/) | Sóc Năng Động |
| `word_photos/pristine.webp` | [Sardinia Beach View with Clear Blue Waters](https://www.pexels.com/photo/38818652/) | Petra Nesti |
| `word_photos/pure.webp` | [Anonymous black man touching blooming flower](https://www.pexels.com/photo/7533456/) | SHVETS production |
| `word_photos/queen.webp` | [White Chess Queen Piece on Wooden Surface](https://www.pexels.com/photo/28868914/) | Doğan Alpaslan  Demir |
| `word_photos/rain.webp` | [Raindrops on Window with Gloomy Background](https://www.pexels.com/photo/30667874/) | Bade Saba |
| `word_photos/raven.webp` | [Close-up of the Head of a Raven](https://www.pexels.com/photo/16680290/) | Matt Richmond |
| `word_photos/reef.webp` | [Fish and Plants on Sea Bottom](https://www.pexels.com/photo/16968569/) | Francesco Ungaro |
| `word_photos/refuge.webp` | [Log house on grassy meadow near mountains](https://www.pexels.com/photo/4406354/) | eberhard grossgasteiger |
| `word_photos/release.webp` | [Sky Lantern Festival with Glowing Lanterns at Night](https://www.pexels.com/photo/30271030/) | Naro K |
| `word_photos/rift.webp` | [Rocks in Canyon in Golden Light](https://www.pexels.com/photo/26838179/) | Nigar Garay |
| `word_photos/river.webp` | [Rocks in a River](https://www.pexels.com/photo/8945510/) | Sostene Costantino |
| `word_photos/rune.webp` | [Runestone in Östergötlands Län, Sweden](https://www.pexels.com/photo/34000911/) | Damir K |
| `word_photos/sacred.webp` | [Ancient Ruins In Sunlit Outdoor Landscape](https://www.pexels.com/photo/38267989/) | Ayşegül  Aytören |
| `word_photos/savanna.webp` | [Tree Growing in Field in Wild Nature](https://www.pexels.com/photo/10800257/) | Mary |
| `word_photos/sea.webp` | [Serene Ocean Horizon at Twilight](https://www.pexels.com/photo/31742157/) | gi gi |
| `word_photos/self.webp` | [A Woman in Bathrobe Standing by the Window](https://www.pexels.com/photo/8946369/) | KoolShooters |
| `word_photos/serenity.webp` | [Lake in a Mountain Valley](https://www.pexels.com/photo/18094919/) | Amit  Majhi |
| `word_photos/shadow.webp` | [Silhouetted Shadows on Urban Building Wall](https://www.pexels.com/photo/36534846/) | Letícia Alvares |
| `word_photos/shaman.webp` | [Andean Shaman Blowing a Conch Shell in Cusco](https://www.pexels.com/photo/29854840/) | Da vid |
| `word_photos/silence.webp` | [Snow-Covered Coastal Landscape](https://www.pexels.com/photo/19727091/) | Frank Cone |
| `word_photos/sister.webp` | [Photograph of a Girl Smiling while Hugging Her Sibling](https://www.pexels.com/photo/6668281/) | cottonbro studio |
| `word_photos/sky.webp` | [Bright Blue Sky with Fluffy White Clouds](https://www.pexels.com/photo/38459847/) | Büşranur |
| `word_photos/smoke.webp` | [Close up of Smoke](https://www.pexels.com/photo/11516523/) | Marek Piwnicki |
| `word_photos/snow.webp` | [Snowy Street in Amsterdam Winter Wonderland](https://www.pexels.com/photo/39450849/) | Firdavs Murodov |
| `word_photos/solace.webp` | [Bench in the Forest by the River](https://www.pexels.com/photo/17957808/) | Râmbeț Ioana |
| `word_photos/soul.webp` | [Serene Candlelight in Dark Ambiance](https://www.pexels.com/photo/31966191/) | Oleg Nagovski |
| `word_photos/spirit.webp` | [Photo of Trees in the Woods](https://www.pexels.com/photo/14951695/) | Lucas Scheijde |
| `word_photos/star.webp` | [Stars on Night Sky over Tree](https://www.pexels.com/photo/18409140/) | kublizz |
| `word_photos/still.webp` | [Trees by the Lake](https://www.pexels.com/photo/11268044/) | Samuele Galiazzo |
| `word_photos/stone.webp` | [Textured Black and White Pebble Arrangement](https://www.pexels.com/photo/40278034/) | Peter Caretta |
| `word_photos/storm.webp` | [Dramatic Stormy Seascape with Dark Clouds](https://www.pexels.com/photo/38790017/) | Peter Steiner 🇨🇭 1973 |
| `word_photos/sun.webp` | [Photo](https://www.pexels.com/photo/38310882/) | Joost van Os |
| `word_photos/tender.webp` | [Close-up of Pink Tulips in Bloom Outdoors](https://www.pexels.com/photo/31603569/) | Cup of Honey Lemon |
| `word_photos/thought.webp` | [A person sitting at a table with a view of mountains](https://www.pexels.com/photo/28318328/) | Ruben Reijgwart |
| `word_photos/thunder.webp` | [A cloudy sky with some clouds and some airplanes](https://www.pexels.com/photo/17725089/) | Outlaw Design Studio |
| `word_photos/tide.webp` | [Waves on a Beach](https://www.pexels.com/photo/25785874/) | fzaytt |
| `word_photos/time.webp` | [Luxury Pocket Watch on Leaves](https://www.pexels.com/photo/18359903/) | Ömer  BÜLBÜL |
| `word_photos/totem.webp` | [Trees near a Totem Pole](https://www.pexels.com/photo/13244365/) | Wendy Wei |
| `word_photos/tree.webp` | [Trees and Bushes in Countryside](https://www.pexels.com/photo/18641550/) | Georgi Kanov |
| `word_photos/tribe.webp` | [A man in traditional african clothing is dancing](https://www.pexels.com/photo/27433167/) | Tosin Ayano |
| `word_photos/truth.webp` | [Open Book in Low Light on Wooden Table](https://www.pexels.com/photo/28426413/) | night of the light |
| `word_photos/valley.webp` | [Mountain Landscape with Green Pastures in a Valley](https://www.pexels.com/photo/17024839/) | Beyza Kaplan |
| `word_photos/vision.webp` | [Human Eye](https://www.pexels.com/photo/2440264/) | Lukáš Dlutko |
| `word_photos/voice.webp` | [Microphones Inside the Recording Studio](https://www.pexels.com/photo/4988132/) | Tima Miroshnichenko |
| `word_photos/void.webp` | [Door to Dark Room](https://www.pexels.com/photo/10875019/) | Mathias Reding |
| `word_photos/warrior.webp` | [Silhouette of Samurai with Sword Ready to Strike](https://www.pexels.com/photo/34395639/) | Kalz📸🇺🇬 Michael |
| `word_photos/washington.webp` | [Washington Monument on a Clear Day](https://www.pexels.com/photo/39875914/) | Cristian Loayza |
| `word_photos/water.webp` | [High-Speed Photography of Waterdrops](https://www.pexels.com/photo/9667643/) | cottonbro studio |
| `word_photos/white.webp` | [Wrinkled Desert Dune](https://www.pexels.com/photo/17759126/) | Amanda Sweeney |
| `word_photos/will.webp` | [Person Standing on Mountain Top](https://www.pexels.com/photo/13311790/) | Marija van Velzen |
| `word_photos/wind.webp` | [Green Grass Field](https://www.pexels.com/photo/13267031/) | Jonathan Borba |
| `word_photos/wisdom.webp` | [Close-up of Eurasian Eagle-Owl in Urban Setting](https://www.pexels.com/photo/36796546/) | Atai Anarbek |
| `word_photos/woman.webp` | [Portrait of Woman with Short Hair in Black and White](https://www.pexels.com/photo/18890524/) | Alexander Krivitskiy |
| `word_photos/worship.webp` | [Priest Performing Aarti at Pashupatinath Temple](https://www.pexels.com/photo/40911285/) | Govind Rai |
| `word_photos/zenith.webp` | [Sunrise Over Clouds in Gomi, Guria, Georgia](https://www.pexels.com/photo/37564202/) | MuffinLand |

## Practice word-card animation — `assets/video/silver-waves.mp4` (Dec 4 2026)

| Asset | Source | Licence |
|---|---|---|
| `video/silver-waves.mp4` and `silver-waves-poster.webp` | "Waves, Arctic" free VJ loop by ImmerGround, [immerground.com/loops](https://immerground.com/loops) (file `immerground-thermal-waves-arctic-1080p.mp4`). Cropped to the centre, scaled to 288 px, turned to silver-white on black with a soft glow, re-encoded H.264 (about 530 KB) | CC0 1.0 (no credit needed; credited anyway) |

## Sound picker — “Soft chords” (Dec 9, 2026)

| Asset | Source | Notes |
|---|---|---|
| `words/ohayo/*_music6.m4a` (the “Soft chords” version of each Ohayo stage; Ohayo is the only teacher word bundled since Dec 11, 2026, the same files are made for other words when they are added again) | Supplied by Ribon Patil (NowssB owner), Dec 9 2026: his own background-music track with the spoken word cut out (demucs vocal separation, 3.06 s seamless loop built by `tool/audio/mix_chords.py`) | Plays under the teacher's voice; it is the default Sound |
| `images/sound_beds/chords.webp` | [Mount Fuji (morgenrot)](https://commons.wikimedia.org/wiki/File:Mount_Fuji_(morgenrot).jpg) by Alpsdake, cropped to the sky, CC BY-SA 3.0 | Photo on the “Soft chords” card in the Sound picker (full credit in `../ATTRIBUTIONS.md`) |

## Word photos — konnichiwa, namaskar, ohayo, kudasai, arigatou, ragazzo, abu_dhabi (Dec 9, 2026)

| Asset | Source | Licence |
|---|---|---|
| `word_photos/konnichiwa.webp` | Senbon torii path at Fushimi Inari-taisha, by Josep M. Gracia (Wikimedia Commons) | CC BY-SA 4.0 |
| `word_photos/namaskar.webp` | Ancient Lotus, by Buchio Takano (Wikimedia Commons) | CC BY-SA 3.0 |
| `word_photos/ohayo.webp` | The morning sun and the morning mist (Ojiya City), Niigata, by Koichi Hayakawa (Wikimedia Commons) | CC BY-SA 2.0 |
| `word_photos/kudasai.webp` | Japanese tea tray with two cups of matcha, by WorldContributor (Wikimedia Commons) | CC BY-SA 4.0 |
| `word_photos/arigatou.webp` | Spring is here, by Pavlina Jane (Wikimedia Commons) | CC BY-SA 2.0 |
| `word_photos/ragazzo.webp` | 1963 Venice, Robert feeding pigeons, by Donald Judge (Wikimedia Commons) | CC BY 2.0 |
| `word_photos/abu_dhabi.webp` | Sheikh Zayed Mosque Silhouette (Sheikh Zayed Grand Mosque, Abu Dhabi, at sunset), by PotatoWitch (Wikimedia Commons) | CC BY-SA 4.0 |

All cropped to 4:5 and re-encoded as 720 px WebP. Authors and licences are listed in `../ATTRIBUTIONS.md`.

## Player pre-entry screen — `assets/player_entry/` (Dec 24, 2026)

| Asset | Source | Notes |
|---|---|---|
| `player_entry/orb_calm.png` | Original orb art made for NowssB for the Player pre-entry screen (`e8409dd5`), matching Ribon's DYCp1ScDMvB slide 9 reference; no third-party source | Coral frosted glass focus orb ("Calm") |
| `player_entry/orb_clarity.png` | Original orb art made for NowssB for the Player pre-entry screen (`e8409dd5`), matching Ribon's DYCp1ScDMvB slide 9 reference; no third-party source | Lavender frosted glass focus orb ("Clarity") |
| `player_entry/orb_evening.png` | Original orb art made for NowssB for the Player pre-entry screen (`e8409dd5`), matching Ribon's DYCp1ScDMvB slide 9 reference; no third-party source | Teal and gold frosted glass focus orb ("Evening") |
| `player_entry/orb_calm_loop.mp4` | Looping animation of `player_entry/orb_calm.png` made for NowssB (`ce992067`); no third-party source | Slow living-glass motion inside the Calm orb |
| `player_entry/orb_clarity_loop.mp4` | Looping animation of `player_entry/orb_clarity.png` made for NowssB (`ce992067`); no third-party source | Slow living-glass motion inside the Clarity orb |
| `player_entry/orb_evening_loop.mp4` | Looping animation of `player_entry/orb_evening.png` made for NowssB (`ce992067`); no third-party source | Slow living-glass motion inside the Evening orb |
| `player_entry/orb_amber_core_loop.mp4` | Original looping orb animation made for NowssB (`ce992067`); no third-party source | Amber core loop on the Player pre-entry screen |
| `player_entry/pre_entry_glass_backdrop.jpg` | Original atmospheric backdrop made for NowssB (`ce992067`); no third-party source | Backdrop behind the Daily Goal liquid glass |

## NowssB icon — `assets/icons/nowssb-mark-v2.png` (Dec 24, 2026)

| Asset | Source | Notes |
|---|---|---|
| `icons/nowssb-mark-v2.png` | Ribon Patil's (NowssB owner) current NowssB icon, logo v4 (`9fa45780`): headphones "o" sound wordmark | Real NowssB logo in the glass sidebar menu; copied from the repo root `assets/icons/` by `tools/flutter-assets.mjs` |

## Bundled Google Fonts — `assets/google_fonts/` (Dec 24, 2026)

| Asset | Source | Licence |
|---|---|---|
| `google_fonts/DMSans-Light.ttf`, `DMSans-Regular.ttf`, `DMSans-Medium.ttf`, `DMSans-SemiBold.ttf`, `DMSans-Bold.ttf`, `DMSans-ExtraBold.ttf` | DM Sans by Colophon Foundry, Jonny Pinhorn and Indian Type Foundry, Google Fonts (`google/fonts` repo, `ofl/dmsans`), static instances of the variable font at optical size 14 (`fonts.google.com/specimen/DM+Sans`) | SIL Open Font License 1.1 (`google_fonts/OFL-DMSans.txt`) |
| `google_fonts/Outfit-ExtraLight.ttf`, `Outfit-Light.ttf`, `Outfit-Regular.ttf`, `Outfit-Medium.ttf`, `Outfit-SemiBold.ttf`, `Outfit-Bold.ttf` | Outfit by Rodrigo Fuenzalida and The Outfit Project Authors, Google Fonts (`ofl/outfit`), static instances of the variable font | SIL Open Font License 1.1 (`google_fonts/OFL-Outfit.txt`) |
| `google_fonts/Lora-Regular.ttf`, `Lora-Medium.ttf`, `Lora-SemiBold.ttf`, `Lora-Bold.ttf` | Lora by Cyreal, Google Fonts (`ofl/lora`), static instances of the variable font | SIL Open Font License 1.1 (`google_fonts/OFL-Lora.txt`) |

Served to `google_fonts` from the bundle so app text never depends on a fonts.gstatic.com download.

## Intro guide photos — `assets/intro_guide/`

| Asset | Source | Notes |
|---|---|---|
| `intro_guide/earn-1-background.jpg` | Existing bundled `notes/notes_cream_portrait.jpg` | Cropped and desaturated for the one-time intro guide |
| `intro_guide/earn-1-capsule.jpg` | Existing bundled `notes/notes_sunlit_reflection.jpg` | Portrait crop for the intro headline |
| `intro_guide/earn-1-slider.jpg` | Existing bundled `notes/notes_sunlit_reflection.jpg` | Square portrait crop for the intro slider |
| `intro_guide/earn-2-background.jpg` | Existing bundled `notes/notes_sepia_walk.jpg` | Cropped and desaturated for the one-time intro guide |
| `intro_guide/earn-2-capsule.jpg` | Existing bundled `notes/notes_cream_portrait.jpg` | Portrait crop for the intro headline |
| `intro_guide/earn-2-slider.jpg` | Existing bundled `notes/notes_cream_portrait.jpg` | Square portrait crop for the intro slider |
| `intro_guide/earn-3-background.jpg` | Existing bundled `store_bg/store-mood-05.jpg` | Cropped and desaturated for the one-time intro guide |
| `intro_guide/earn-3-capsule.jpg` | Existing bundled `images/breath_portrait.jpg` | Portrait crop for the intro headline |
| `intro_guide/earn-3-slider.jpg` | Existing bundled `images/breath_portrait.jpg` | Square portrait crop for the intro slider |
| `intro_guide/earn-4-background.jpg` | Existing bundled `store_bg/store-mood-07.jpg` | Cropped and desaturated for the one-time intro guide |
| `intro_guide/earn-4-capsule.jpg` | Existing bundled `notes/notes_warm_lean.jpg` | Portrait crop for the intro headline |
| `intro_guide/earn-4-slider.jpg` | Existing bundled `notes/notes_warm_lean.jpg` | Square portrait crop for the intro slider |
| `intro_guide/player-1-background.jpg` | Existing bundled `notes/notes_sunlit_reflection.jpg` | Cropped and desaturated for the one-time intro guide |
| `intro_guide/player-1-capsule.jpg` | Existing bundled `notes/notes_sunlit_reflection.jpg` | Portrait crop for the intro headline |
| `intro_guide/player-1-slider.jpg` | Existing bundled `notes/notes_sunlit_reflection.jpg` | Square portrait crop for the intro slider |
| `intro_guide/player-2-background.jpg` | Existing bundled `images/mini_expand_full.jpg` | Cropped and desaturated for the one-time intro guide |
| `intro_guide/player-2-capsule.jpg` | Existing bundled `images/breath_portrait.jpg` | Portrait crop for the intro headline |
| `intro_guide/player-2-slider.jpg` | Existing bundled `images/breath_portrait.jpg` | Square portrait crop for the intro slider |
| `intro_guide/player-3-background.jpg` | Existing bundled `store_bg/store-mood-09.jpg` | Cropped and desaturated for the one-time intro guide |
| `intro_guide/player-3-capsule.jpg` | Existing bundled `notes/notes_cream_portrait.jpg` | Portrait crop for the intro headline |
| `intro_guide/player-3-slider.jpg` | Existing bundled `notes/notes_cream_portrait.jpg` | Square portrait crop for the intro slider |
| `intro_guide/player-4-background.jpg` | Existing bundled `images/quotes_dusk_bg.jpg` | Cropped and desaturated for the one-time intro guide |
| `intro_guide/player-4-capsule.jpg` | Existing bundled `notes/notes_sunlit_reflection.jpg` | Portrait crop for the intro headline |
| `intro_guide/player-4-slider.jpg` | Existing bundled `notes/notes_sunlit_reflection.jpg` | Square portrait crop for the intro slider |
| `images/quotes_calendar_flow_bg.jpg` | Original image generated for NowssB (Grok Bot image generation, Dec 30 2026); glossy cyan liquid form on the left, pale grey top-right, warm orange glow mid-right, teal wash at the bottom. No third-party source, no logos, no people. | Quotes calendar backdrop behind the liquid-glass week card |
| `brand/calendar_logo.png` | Owner-supplied NowssB mark (`nowssb-logo-light.png`), trimmed of empty padding. White body for the coloured calendar header. | Quotes calendar header mark beside the NowssB label |
| `images/quotes_cal/row_*.png` | Original circular row marks generated Dec 30 2026 (quote, heart, save, sun, wave, calendar, leaf). | Round icons on quotes calendar list rows |
| `flutter_video/quotes_calendar_flow_loop.mp4` | Original looping backdrop derived from `images/quotes_calendar_flow_bg.jpg`, Dec 30 2026; 540×960, H.264 Main 3.1, muted, ~171 KB. | Subtle motion behind the quotes calendar glass |
| `flutter_video/quotes_calendar_flow_loop_poster.webp` | First frame of the quotes calendar loop. | Poster while the calendar loop opens |
| `request/flow_word_scene.jpg` | Original cinematic photograph generated for NowssB (Dec 30 2026): unmarked silver pendant with iridescent lens and pink frosted body, hanging on a black cord against navy fabric with a hand. No third-party source, no logos, no brand marks, no headphones. | Word-request flow backdrop |
| `request/flow_meaning_scene.jpg` | Original cinematic photograph generated for NowssB (Dec 30 2026): unmarked silver pendant with iridescent lens and cyan-violet frosted body, hanging on a black cord against navy fabric with a hand. No third-party source, no logos, no brand marks, no headphones. | Meaning-request flow backdrop |
