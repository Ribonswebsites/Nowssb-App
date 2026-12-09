# Scorer accuracy — Dec 1, 2026

## Why the teacher got 44 on a real phone

The old overall score was one DTW distance passed through a very steep
curve (a cliff about 0.06 wide), multiplied by a "shape" factor that was 65 %
rhythm, with a rhythm veto that capped the score at 60. It was tuned by
scoring each recording against a degraded copy of the *same* waveform. A
real take is a new performance: the timing and the held sounds differ, so
it landed on the steep part of the curve. Simulated here, the teacher's
other take of the same word through a phone scored 4–51 (mean 77) on the
old scorer. Two capture problems made it worse. First, the take stopped
after only 180 ms of quiet once the light passed the word, which cut slower
takes. Second, hum and rumble counted as "voice" when the take was trimmed.

## What the score is now

`lib/pronunciation/shabda/match_score.dart` and `word_match.dart`:

* Spoken part only (trimmed on the 250 Hz–3.8 kHz speech band; level and
  SNR also measured there), spectral noise gate (now starting closed and
  without the edge click), peak level normalised.
* MFCC c1–c12 with per-take mean/variance normalisation (removes the
  phone's microphone colour and the level), with and without deltas.
* Symmetric DTW, normalised by path weight, band 0.5, up to 12 frames free
  at each end (a late start or an early stop is not punished).
* Each distance is divided by the distance to the recording played
  backwards (same sounds, wrong order). This makes the number mean "the
  same sounds in the same order", independent of voice and room.
* Match value z = 63.4 − 20.7·d − 20.1·(d/d_back) − 30.4·(d′/d′_back)
  (logistic fit, checked leave-one-word-out), mapped to 0–100 by a fixed
  monotone curve. Pace only costs points outside 0.7–1.45× the recording.
  No rhythm veto.
* A voice clearly higher or lower than the teacher's (a woman or a child) is
  also tried with the mel bank warped part of the way towards his. This
  happens only when the plain take already shows the recording's sounds in
  order, so a warp cannot turn another word into this one.
* Deterministic, on device, no network. Each take is about 50 ms (median),
  91 ms at worst on the CI-class VM (so roughly 150–270 ms on a mid phone).
* Take auto-stop: 350 ms of quiet after the light has passed the word
  (it was 180 ms). There is a hard limit of 1 s + 0.7 × the recording's
  length, so a take up to about 1.7× slower is not cut.

## Evaluation (simulated phone takes; real app takes were not available)

Made with `/workspace/score-fix-eval` (Praat PSOLA, kept off the repo
because it holds copies of the recordings). Each recording is scored
against its own `_ref_clean.wav`.

* **channel** is the brief's set: the teacher's raw take, ±10 % tempo,
  ±1 semitone, an 8–16 kHz phone band, AGC/compressor, room reverb
  (DRR 2–12 dB), pink noise + hum at 10–30 dB SNR, gain −12…+10 dB, and
  clipped ends.
* **fresh** is new performances made with Praat (a duration tier, a new
  pitch contour, ±6 % formants), then the same phone channel.
* **retake** is the teacher's *other* take of America through the phone.

The fitted constants were checked on a holdout set made with a different
random seed.

| set | brief set (channel) | fresh kinds (plain/slow/fast/8 kHz/clipped/hot) | retake | other words (812 pairs) | noise / silence |
|---|---|---|---|---|---|
| train   | mean 98.8, min 75 | mean 97.9–99.5 per kind, min 86 | mean 89.4, min 57 | max 19, 0 over 40 | 0 |
| holdout | mean 99.5, min 90 | mean 94.4–99.4 per kind, min 57 (one clipped Ram Ram take) | mean 91.8, min 69 | max 33, 0 over 40 | 0 |

The app-side CI check is `test/practice_live_take_test.dart`. It does the
phone channel in Dart (deterministic) on every shipped recording: 70
teacher takes have mean 99.7 and min 92, and 96 different-word takes have
max 17. Silence, noise and hum are never scored, and it also checks that
the tips are truthful.

Weak spots (honest): a take that is both clipped hard at the start and end
*and* noisy can drop to the 50s–60s, and the teacher's own second take of
America scores 57–100 (a genuinely different performance). Stages 2 and 3
of America are the same word, so they score each other high on purpose.

---

# Older numbers (Nov 24, old scorer)


Each stage is scored against its **clean** recording
(`assets/words/<word>/<word>_stage<N>_ref_clean.wav`, 16 kHz, made from the
mastered `_clean.m4a`). The "take" is the teacher's ORIGINAL raw take of the
same stage (`_ref.wav`), degraded with ffmpeg the way a phone in a room
would (`scorer_eval_clips.sh`). Scores are the calibrated numbers the app
shows; `*` = did not pass (pass = 70+ and the whole word said).

Other words = every other word's stages scored against this stage (must stay
under 50). Clips: `CLIPS=<dir> bash scorer_eval_clips.sh`.

```
stage               orig  noise20  noise15  noise10   reverb    phone  gain+12  gain-12tempo0.75tempo0.85tempo1.15 tempo1.3  pitch-2   pitch2  silence    combo   | other words (max)
america_s1            95       96       96       96       88       92       91       95       95       94       96       94       86       82       95      67*   | max 45 ~america_s2:67
america_s2            97       97       97       97       88       92       98       97       97       97       97       94       89       87       97       74   | max 46 ~america_s1:62
ramram_s1             98       98       98       98       84       91       96       98       97       97       97       97       86       86       98       84   | max 38 ~ramram_s2:35 ~ramram_s3:47
ramram_s2             96       96       97       97       85       91       96       96       95       96       95       94       85       80       96       75   | max 39 ~ramram_s1:34 ~ramram_s3:44
ramram_s3             97       97       97       97       87       94       96       97       96       96       96       95       89       89       97       87   | max 45 ~ramram_s1:42 ~ramram_s2:39
washington_s1         83       83       83       85       75      60*       71       83       89       93       93       79       87       80       84      56*   | max 49 ~washington_s2:39
washington_s2         90       89       92       90       82      61*       92       90       84       79       74       92       87       82       88      62*   | max 37 ~washington_s1:45
same word degraded: min 56  median 93  >=75: 104/112
other words: max 49  median 33  <50: 64/64
same word other stage: [67, 62, 35, 47, 34, 44, 42, 39, 39, 45]

```

Summary: same word degraded — min 56, median 93, 104 of 112 at 75+.
Different words — max 49, median 33, 64 of 64 under 50.

Weak spots (honest): the "combo" clip (everything at once: delay, 15 %
faster, 1 semitone up, phone band, echo, noise, compressor) for America 1
and both Washington stages, and the telephone band (300–3400 Hz) for
Washington — the long word loses its "sh" and final "n" there. A real phone
records the full band, so this is the worst case.

The committed CI check is `test/scorer_robustness_test.dart` (the same idea,
degradations made in Dart: gain ±12 dB, noise 15 dB, echo, silence,
speed 0.9×/1.1×, plus all cross-word pairs).

## Dec 9, 2026 — ten words: checked against the other words

Seven more words in the teacher's voice (Konnichiwa, Namaskar, Ohayo,
Kudasai, Arigatou, Ragazzo, Abu Dhabi; 27 stages in all). One speaker's
words can sit as close to each other as two of his takes of one word, so
the plain match let some pairs through: Abu Dhabi stage 1 against Arigatou
stage 2, Konnichiwa 3 against Arigatou 3, Abu Dhabi 1 against America 2
scored up to 96. No re-weighting of the match fixed that without failing
his own phone takes (checked by logistic and LP fits, also with a tight-band
order ratio and with a per-recording offset).

What fixed it is the library itself: a take is also matched against every
other word's recordings (all stages). If one of them matches better, the
take is that word, and its match drops by 3× the margin plus 2
(`libraryZ` in `match_score.dart`). With that check in place the plain match
gives a take of this word 3.5 more (a poor phone, a noisy room). The app
loads the other recordings once per session in the background
(`OtherWordRecordings`); scoring a take against all of them adds about
0.2 s.

The teacher's own recording also read as "part left out" against itself
for Ohayo 1 and Ragazzo 3 (breathy, quiet stretches the voice detector
still calls speech). "Missing" now only counts where the recording itself
is within 24 dB of its own peak (`shabda_scorer.dart`).

Results (Dart, same simulations as the CI tests):

* teacher through a phone, 27 stages × 10 phones: mean 99.7, min 76;
* the accuracy table (all 27 stages): own take 97–100 in every condition,
  America 1↔2 96–100, a different word (1308 pairs) 0;
* a different word through the same phone: see the CI log
  (`practice_live_take_test.dart`).
