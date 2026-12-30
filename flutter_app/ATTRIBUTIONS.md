# Attributions

Third-party animation code and assets used by the app, with their source
and licence. Add a row here before bundling any new Lottie/Rive file, and
only bundle files whose licence is MIT, Apache-2.0, CC0 or CC-BY (credit
below). Anything with unclear terms stays out.

## UI Editor animation library (`lib/admin/layout/anims/`)

All 87 drawn animations (orbs, loaders, backgrounds, particles,
celebrations) are original procedural Flutter code written for this app
(CustomPainter + Ticker). No Lottie or Rive files were added for them.

| What | Source | Licence |
|---|---|---|
| The 6 thinking orbs (Composing, Listening, Solving, Working, Searching, Shaping) | [`flutter_thinking_orbs`](https://pub.dev/packages/flutter_thinking_orbs) 0.1.0 by Bright Sunu, a port of [thinking-orbs](https://github.com/Jakubantalik/thinking-orbs) | MIT |
| Entrance and loop effects | [`flutter_animate`](https://pub.dev/packages/flutter_animate) by Grant Skinner | BSD-3-Clause |
| Liquid glass renderer, vendored at `third_party/liquid_glass_renderer` with an OpenGL ES sampling fix for Flutter 3.47+ | [`liquid_glass_renderer`](https://pub.dev/packages/liquid_glass_renderer) 0.2.0-dev.4 by Tim Lehmann for whynotmake.it | MIT |

## Practice stage music (`assets/words/<word>/*_music*.m4a`)

The "With music" versions of each teacher stage play the teacher's own
recording over a background bed: the music plays at the start, ducks under
the voice in the middle, and comes back at the end. The voice is the
teacher's recording only; nothing synthetic.

Which recordings ship (Dec 11, 2026): all teacher word recordings were
removed from the app, then Ohayo (3 stages) was added back. So
`assets/words/` holds only `ohayo/` right now. The other words (america,
ramram, washington, konnichiwa, namaskar, kudasai, arigatou, ragazzo,
abu_dhabi) are not bundled until they are added again; the credits below
still apply to them when they are.

| What | Source | Licence |
|---|---|---|
| Background drone | “meditationdrone1.wav” by Jim-Bretherick, [freesound.org/s/674255](https://freesound.org/s/674255/) | CC0 1.0 |
| Background “Warm pad” and “Singing bowl” (stage `_music2` / `_music3` versions) | Synthesised from sine waves for NowssB by `tool/audio/make_beds.py`; mixed and ducked by `tool/audio/mix.py` | CC0 1.0 (own work) |
| Background “Bansuri” and “Tanpura” (stage `_music4` / `_music5` versions) | Synthesised for NowssB (flute tone with breath and vibrato; four plucked strings with jawari brightness) by `tool/audio/make_beds.py`; all five beds re-mastered by `tool/audio/master.py` (voice −14 LUFS, bed about 12 dB under, ducked) | CC0 1.0 (own work) |
| Sound picker photo “Drone” (`assets/images/sound_beds/drone.webp`) | [Himalaya Mountains seen at sunset in Kaule Nepal](https://commons.wikimedia.org/wiki/File:Himalaya_Mountains_seen_at_sunset_in_Kaule_Nepal.jpg) by julesair, cropped | CC BY-SA 2.0 |
| Sound picker photo “Warm pad” (`pad.webp`) | [Light in Darkness](https://commons.wikimedia.org/wiki/File:Light_in_Darkness.jpg) by Susmitad830, cropped | CC BY-SA 3.0 |
| Sound picker photo “Singing bowl” (`bowl.webp`) | [Playing a hand-forged Nepalese singing bowl with a felt mallet during studio recording in Bratislava](https://commons.wikimedia.org/wiki/File:Playing_a_hand-forged_Nepalese_singing_bowl_with_a_felt_mallet_during_studio_recording_in_Bratislava.jpg) by JAMBATI eu, cropped | CC BY 4.0 |
| Sound picker photo “Bansuri” (`bansuri.webp`) | [All scales of Bansuris in a set](https://commons.wikimedia.org/wiki/File:All_scales_of_Bansuris_in_a_set.jpg) by Vamsivadrevu, cropped | CC BY-SA 4.0 |
| Sound picker photo “Tanpura” (`tanpura.webp`) | [A pair of female vocal tanpuras](https://commons.wikimedia.org/wiki/File:A_pair_of_female_vocal_tanpuras.jpg) by Martin spaink, cropped | CC BY-SA 3.0 |
| Sound picker photo “Voice only” (`voice.webp`) | [Studio microphone with pop-shield crop](https://commons.wikimedia.org/wiki/File:Studio_microphone_with_pop-shield_crop.jpg) by Galak76, cropped | CC BY-SA 3.0 |
| Sound picker bed “Soft chords” (stage `_music6` versions) | Ribon Patil's own supplied track with the spoken word cut out (demucs vocal separation, loop made by `tool/audio/mix_chords.py`) | Supplied by the owner for NowssB |
| Sound picker photo “Soft chords” (`chords.webp`) | [Mount Fuji (morgenrot)](https://commons.wikimedia.org/wiki/File:Mount_Fuji_(morgenrot).jpg) by Alpsdake, cropped to the sky | CC BY-SA 3.0 |
| Voice noise reduction (build time only, not shipped) | ffmpeg `arnndn` with `std.rnnn` from [richardpl/arnndn-models](https://github.com/richardpl/arnndn-models) | BSD-3-Clause |

## Not yet traced

`assets/anim/thinking/` and `assets/anim/loaders/` (the admin orb picker's
Lottie gallery, added in c5564e52 as "NowssB gold recolor") have no source
URL or licence on record. They are not part of the editor's animation
library. Trace their origin and licence and record them here, or replace
them.

## Practice word-card animation (`assets/video/silver-waves.mp4`)

| What | Source | Licence |
|---|---|---|
| Silver waves loop on the Practice word card | "Waves, Arctic" free VJ loop by ImmerGround, [immerground.com/loops](https://immerground.com/loops), cropped and re-encoded | CC0 1.0 |

## Word photos for the newer teacher words (`assets/word_photos/`)

Cropped to 4:5 and re-encoded as 720 px WebP. The voices are the teacher's own recordings (hiss removed with `arnndn`, see above); built by `tool/audio/build_words_dec9.py`.

| Word | Source | Licence |
|---|---|---|
| `konnichiwa.webp` | [Senbon torii path at Fushimi Inari-taisha](https://commons.wikimedia.org/wiki/File:FUS_-_Senbon_torii_path_at_Fushimi_Inari-taisha,_Kyoto,_Japan,_2015.jpg) by Josep M. Gracia | CC BY-SA 4.0 |
| `namaskar.webp` | [Ancient Lotus](https://commons.wikimedia.org/wiki/File:Ancient_Lotus_(158111077).jpeg) by Buchio Takano | CC BY-SA 3.0 |
| `ohayo.webp` | [The morning sun and the morning mist (Ojiya City), Niigata](https://commons.wikimedia.org/wiki/File:The_morning_sun_and_the_morning_mist_(Ojiya_City)_Niigata_-_Flickr_-_Japanese_beauty.jpg) by Koichi Hayakawa | CC BY-SA 2.0 |
| `kudasai.webp` | [Japanese tea tray with two cups of matcha](https://commons.wikimedia.org/wiki/File:Japanese_tea_tray_with_two_cups_of_matcha_along_with_some_sweets_during_a_tea_ceremony.jpg) by WorldContributor | CC BY-SA 4.0 |
| `arigatou.webp` | [Spring is here](https://commons.wikimedia.org/wiki/File:Spring_is_here_-_Flickr_-_pavlinajane.jpg) by Pavlina Jane | CC BY-SA 2.0 |
| `ragazzo.webp` | [1963 Venice, Robert feeding pigeons](https://commons.wikimedia.org/wiki/File:1963_Venice_Robert_feeding_pigeons_Granmas_in_background_(50874992613).jpg) by Donald Judge | CC BY 2.0 |
| `abu_dhabi.webp` | [Sheikh Zayed Mosque Silhouette](https://commons.wikimedia.org/wiki/File:Sheikh_Zayed_Mosque_Silhouette.jpg) (Sheikh Zayed Grand Mosque, Abu Dhabi, at sunset) by PotatoWitch | CC BY-SA 4.0 |
