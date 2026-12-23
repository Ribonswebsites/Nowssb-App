/* ── Background video pre-warmer ──────────────────────────────────────────
   All the decorative/looping <video> tags across the app now load with
   preload="none" so they never compete with the initial page load. This
   script quietly downloads each one into Cache Storage (NOT the device's
   visible Downloads/Gallery — a private per-site cache only the app can
   read) once the app has gone idle, so that by the time the user actually
   opens a screen with one of these videos, sw.js can hand it back instantly
   from cache instead of hitting the network. If a screen is opened before
   its video finishes warming, playback just falls back to a normal network
   load exactly like before — this never blocks or breaks anything, it only
   helps once it's done.
   Respects Data Saver / slow connections: skips entirely rather than
   burning someone's mobile data in the background without asking. ── */
(function () {
  if (typeof caches === 'undefined') return;
  /* Capacitor ships these files locally. Background-warming the whole library
     only duplicates a large bundle into Cache Storage and competes with the
     visible clip; mount each clip when it is near the viewport instead. */
  var IS_WEBVIEW = !!(window.Capacitor || /;\s*wv\)/i.test(navigator.userAgent || ''));

  /* MUST match VIDEO_CACHE in sw.js. The service worker deletes every
     nowssb-media-precache-* bucket that is not the current one, so if this
     name lags behind, everything warmed here is wiped on the next
     activation and nothing is ever cached — which is exactly what happened
     when sw.js went to v2 and this stayed on v1. */
  var VIDEO_CACHE = 'nowssb-media-precache-v2';

  function shouldSkip() {
    if (IS_WEBVIEW) return true;
    var c = navigator.connection || navigator.mozConnection || navigator.webkitConnection;
    if (!c) return false;
    if (c.saveData) return true;
    if (c.effectiveType && /2g/.test(c.effectiveType)) return true;
    return false;
  }

  function collectVideoUrls() {
    var urls = [];
    document.querySelectorAll('video').forEach(function (v) {
      var src = v.getAttribute('src');
      if (src) urls.push(src);
      v.querySelectorAll('source[src]').forEach(function (s) { urls.push(s.getAttribute('src')); });
    });
    // Practice player builds its <video> elements dynamically per word, so
    // none of them exist in the DOM yet at this point — nowssb-player.js
    // exposes the full pre-transformed list separately for exactly this.
    if (window.NWSB_PLAYER_VIDEO_URLS) urls = urls.concat(window.NWSB_PLAYER_VIDEO_URLS);
    // and the pictures those clips sit behind — an uncached one is a
    // visible blank on the first word while the clip is still opening
    if (window.NWSB_PLAYER_IMAGE_URLS) urls = urls.concat(window.NWSB_PLAYER_IMAGE_URLS);
    // Same problem, everywhere else it happens: a clip that is only built
    // when a screen opens cannot be found by scanning the DOM before the
    // user goes there, which is precisely when warming it would have helped.
    // Worse for the banners that alternate — only the one currently showing
    // is ever in the document, so its alternates would never be warmed at
    // all. Any file with clips like that appends them here (word pages in
    // part012.js, meaning pages in part026.js, routines in part066.js).
    if (window.NWSB_EXTRA_VIDEO_URLS) urls = urls.concat(window.NWSB_EXTRA_VIDEO_URLS);
    // de-dupe — several screens intentionally reuse the same background video
    urls = urls.filter(function (u, i) { return u && urls.indexOf(u) === i; });
    /* The start animation goes first, ahead of thirty decorative loops. It
       is the one clip that plays on every single launch, so it is the one
       worth having before any of them — the queue is staggered 800ms apart
       and DOM order would have put it behind whatever else is on the page.
       sw.js also grabs it at install; this is the retry path for when that
       failed (offline at install, or a browser that never installed one). */
    var splash = window.NWSB_SPLASH_VIDEO;
    if (splash) {
      var at = urls.indexOf(splash);
      if (at > 0) urls.splice(at, 1);
      if (at !== 0) urls.unshift(splash);
    }
    return urls;
  }

  function warmOne(cache, url) {
    return cache.match(url).then(function (existing) {
      if (existing) return; // already warmed in a previous session
      return fetch(url, { mode: 'cors' })
        .then(function (res) { if (res && res.ok) return cache.put(url, res); })
        .catch(function () { /* cross-origin/network hiccup — just skip it, no retry */ });
    });
  }

  var warmedUrls = {}; // every URL we've ever kicked off a warmOne() for — never re-queue it

  function warmAll(urls) {
    var fresh = urls.filter(function (u) { return !warmedUrls[u]; });
    if (!fresh.length) return;
    fresh.forEach(function (u) { warmedUrls[u] = true; });
    var cache;
    var i = 0;
    function next() {
      if (i >= fresh.length) return;
      var url = fresh[i++];
      warmOne(cache, url).catch(function () {}).then(function () {
        // Still staggered (never fire dozens of fetches in the same tick and
        // choke whatever the user is actively doing), but short — the goal
        // is "download everything soon", not "trickle it in over minutes".
        setTimeout(next, 800);
      });
    }
    caches.open(VIDEO_CACHE).then(function (c) { cache = c; next(); });
  }

  function start() {
    if (IS_WEBVIEW) return;
    if (shouldSkip()) return;
    var urls = collectVideoUrls();
    if (urls.length) warmAll(urls);
  }

  var idle = window.requestIdleCallback || function (cb) { setTimeout(cb, 4000); };
  /* Not while the start animation is playing. requestIdleCallback fires as
     soon as the main thread quietens, which during the splash it does — so
     this was queueing thirty video downloads underneath the one clip that
     is actually on screen, and the clip is what paid for it.
     nwsbSplashWait (index.html) is the callback form; window._nwsbSplashOver
     is the same answer read synchronously. Read the flag rather than latching
     a copy of it, so every file that defers work to it agrees. */
  function splashOver() { return window._nwsbSplashOver !== false; }
  function startAfterSplash() {
    var go = function () { idle(start, { timeout: 8000 }); };
    if (typeof window.nwsbSplashWait === 'function') window.nwsbSplashWait(go);
    else go();
  }
  startAfterSplash();

  // Screens/banners built dynamically after the initial scan (e.g. a store's
  // buy-page video banner, injected via innerHTML only once the user opens
  // it) never existed in the DOM when collectVideoUrls() first ran, so their
  // videos were silently never warmed. Watch for any newly-inserted <video>
  // and warm it too, same rules (Data Saver still respected).
  if ('MutationObserver' in window) {
    var mo = new MutationObserver(function () {
      /* Same reason as above, and this one matters more: the app rewrites
         a great deal of DOM while it boots, so this callback ran over and
         over — each time doing a querySelectorAll('video') across the whole
         document — during the exact seconds the start animation is on
         screen. Nothing is warmed before the clip is done anyway. */
      if (!splashOver()) return;
      if (shouldSkip()) return;
      var urls = collectVideoUrls();
      if (urls.length) warmAll(urls);
    });
    mo.observe(document.documentElement, { childList: true, subtree: true });
  }

  // A PWA install is exactly the moment the user commits to this being a
  // real app on their device — that's the signal to eagerly grab everything
  // right away instead of waiting for idle time, so it's already fast by the
  // time they actually open it again.
  window.addEventListener('appinstalled', function () { start(); });
})();
/* ── Decorative-video playback controller ─────────────────────────────────
   Every looping background video in the app is managed here: play the few
   that are actually on screen, keep everything else paused.

   This used to poll every 500ms and, on every scroll frame, walk each
   video's ancestor chain calling getComputedStyle and getBoundingClientRect.
   With a handful of videos that was fine. It is not fine now — there are
   around thirty, and that work happened per video per frame while the
   finger was moving, which is a forced synchronous layout on the scroll
   path. That is what made scrolling stutter.

   Three changes:
     · An IntersectionObserver reports what is on screen, so scrolling costs
       nothing — no layout reads on the scroll path at all.
     · The expensive part, "is this inside a screen that is currently
       shown", is cached per element and only recomputed when a class
       actually changes, not on every frame.
     · ALL on-screen decorative videos play + loop together. Only fully
       off-screen clips pause. MAX_PLAYING is a soft safety ceiling for
       pathological overlap, not a reason to pause visible siblings.

   Behaviour is otherwise unchanged: only videos this script paused are ever
   resumed, WebRTC streams are never touched, the practice player keeps its
   own pause control, and everything stops when the app is backgrounded.
   ── */
(function () {
  var MARK = 'data-nwsb-vis';
  var IS_WEBVIEW = !!(window.Capacitor || /;\s*wv\)/i.test(navigator.userAgent || ''));
  /* 4 was leaving the smallest clips out. The section discs beside the
     player, the Reader and the eBooks rail are 40px and cost almost
     nothing to decode, but they queued behind full-width banners on the
     same screen and never got a slot — so they sat black. Six covers a
     screen's worth of banners AND the discs on it. */
  /* ── Nothing decorative claims the media notification ─────────────
     Thirteen of the clips in this app carry an audio track, and Android
     treats any video playing with sound as media: the app turns up in the
     notification shade next to a music player, with a play button on the
     lock screen. Every one of these clips is decoration — a banner, a
     background, a set — and the app is not a video player.

     So two things on every play: the clip is muted whatever its markup
     said, and the media session is cleared. The video call is the one
     exception, because that one IS meant to be heard, and the guard steps
     aside entirely if an <audio> element is actually playing — the word
     player's sound is the app's real audio and it keeps its own session. */
  document.addEventListener('play', function (e) {
    var v = e.target;
    if (!v || v.tagName !== 'VIDEO') return;
    if (v.id === 'chatCallRemoteVideo' || v.id === 'chatCallLocalVideo') return;
    if (!v.muted) { try { v.muted = true; v.volume = 0; } catch (err) {} }
    try {
      var a = document.querySelector('audio');
      if (a && !a.paused && !a.ended) return;      /* real audio is playing */
      if (navigator.mediaSession) {
        navigator.mediaSession.metadata = null;
        navigator.mediaSession.playbackState = 'none';
      }
    } catch (err) {}
  }, true);

  /* WebView and mobile browsers become unstable when many H.264 decoders run
     at once. Keep the visible page responsive while allowing the key background
     film plus a few nearby clips to play. */
  /* Soft safety ceiling only. ALL IntersectionObserver-visible clips must
     play + loop together — pausing on-screen siblings to fit a small budget
     is the "only one video plays" bug. Flutter VideoPool.maxLive is 16;
     this soft cap is only for pathological pages with dozens of overlapping
     videos in the same viewport (rare on phone). */
  var MAX_PLAYING = 24;
  var autoPaused = new WeakSet();
  var onScreen = new WeakSet();
  var shownCache = new WeakMap();   // element -> boolean, cleared on class changes
  var tracked = [];

  function hasStaticSource(v) {
    if (v.getAttribute('src')) return true;
    return !!v.querySelector('source[src]');
  }

  /* What is in front of everything else right now, or null.
     A .sub-screen is a full-screen fixed page and the menu is a full-screen
     drawer; when one is open, the home is still there, still .active, and
     completely invisible. The last one in the document is the top of the
     stack, because that is the order they are laid out in. */
  function topLayer() {
    var open = document.querySelectorAll('.sub-screen.open, .menu-drawer.open');
    return open.length ? open[open.length - 1] : null;
  }

  /* Is every ancestor of this video actually being shown? The screens use
     .open / .active classes, so this only changes when a class changes —
     which is why the answer is cached rather than recomputed per frame. */
  function shown(el) {
    if (shownCache.has(el)) return shownCache.get(el);

    /* ── A page over the top means everything under it is not being looked at
       ──────────────────────────────────────────────────────────────────
       This was the bug behind "the background video on that page stopped
       working". Opening a sub-screen does not take .active off the home, so
       every clip on the home still answered "yes, I am shown" and the
       observer still called them on screen — the page is over them, not
       instead of them. Six decoders is the whole budget, the home was
       holding all six, and the page you had actually opened got none. Its
       background film sat on its poster looking broken.

       Nothing under the top layer is shown. It is that simple, and it is
       true of every screen in the app rather than of the two that were
       noticed. */
    var top = topLayer();
    if (top && !top.contains(el)) {
      shownCache.set(el, false);
      return false;
    }

    var ok = true, node = el;
    while (node && node !== document.documentElement) {
      if (node.classList) {
        if (node.classList.contains('sub-screen')) { ok = node.classList.contains('open'); break; }
        if (node.classList.contains('screen'))     { ok = node.classList.contains('active'); break; }
        if (node.classList.contains('menu-drawer')) { ok = node.classList.contains('open'); break; }
      }
      var cs = window.getComputedStyle(node);
      if (cs.display === 'none' || cs.visibility === 'hidden' || parseFloat(cs.opacity) === 0) { ok = false; break; }
      node = node.parentElement;
    }
    shownCache.set(el, ok);
    return ok;
  }

  var io = ('IntersectionObserver' in window) ? new IntersectionObserver(function (entries) {
    entries.forEach(function (e) {
      if (e.isIntersecting) onScreen.add(e.target); else onScreen.delete(e.target);
    });
    queue();
  }, { rootMargin: '15% 0px 15% 0px', threshold: 0.01 }) : null;

  /* ══════════════════════════════════════════════════════════════════
     MOUNTING — a <video> with no src is not a decoder

     The cap above decides how many clips PLAY. It never decided how many
     exist, and that was the real cost: 112 video elements on one home,
     every one of them holding a source, a demuxer and a frame buffer from
     the moment the page parsed. Six were playing. The other hundred and
     six were paying rent.

     So a clip's src is stashed the moment it is tracked and taken straight
     off the element. A second observer with a ONE SCREEN margin puts it
     back when the clip comes near, and takes it off again when it leaves.
     load() after removing the attribute is what actually releases the
     decoder — without it the element keeps what it had.

     Coming back is not a download: these files are in the app. Re-mounting
     is a seek in a local file, and the poster covers the frame or two it
     takes. That is the whole trade — a hundred idle decoders for one
     poster and a few milliseconds.

     What is exempt: the splash (it is the first thing painted and its own
     script owns it), the live call streams, and anything another file
     drives by hand — the hero rail sets and clears its own sources and is
     marked data-nwsb-vis to say so. */
  var STASH = 'data-nwsb-src';
  var near = new WeakSet();     // clip is within a screen of the viewport
  var mine = false;             // this file is the one writing src right now
  /* Feature / page films stay mounted with preload=auto so they load fast
     and never drop their decoder when a scroll pass re-ranks the budget. */
  var FEATURE_SEL = '.hero-bg-vid, .qa-tv-vid, .fpv-video, .nwsb-sub-tv-video, .gsel-bg-vid, ' +
                    '.slm-head-vid, .feat-bgvid, .rd-hub-bgvid, .fp-page-vid, ' +
                    '.wsg-bgvid, .lgp-info-video, .lgp-page-bg-video, ' +
                    '.lgp-actions-tab-vid, .lgp-wa-vid, .orb-video, ' +
                    '.lg-phone-vid, .mp-loading-video, #videoScrollBg, ' +
                    '#videoBg, #videoBg2';
  function isFeature(v) {
    try { return !!(v && v.matches && v.matches(FEATURE_SEL)); } catch (e) { return false; }
  }
  function armLoop(v) {
    if (!v || v._nwsbLoopArmed) return;
    v._nwsbLoopArmed = true;
    try {
      v.muted = true; v.defaultMuted = true; v.loop = true; v.playsInline = true;
      v.setAttribute('muted', ''); v.setAttribute('loop', '');
      v.setAttribute('playsinline', ''); v.setAttribute('webkit-playsinline', '');
      if (v.preload === 'none' || !v.preload) v.preload = 'auto';
      v.setAttribute('preload', 'auto');
    } catch (e) {}
    function go() {
      try {
        if (document.hidden) return;
        if (window._nwsbSplashOver === false && v.id !== 'splashVid') return;
        v.muted = true; v.loop = true;
        var p = v.play(); if (p && p.catch) p.catch(function () {});
      } catch (e) {}
    }
    v.addEventListener('ended', function () {
      try { v.currentTime = 0; } catch (e) {}
      go();
    });
    v.addEventListener('pause', function () {
      /* Only resume clips we are supposed to keep moving — unexpected
         browser/WebView pauses, not deliberate budget pauses. */
      if (v._nwsbBudgetPaused) return;
      if (!v.isConnected) return;
      if (document.hidden) return;
      setTimeout(function () {
        if (v._nwsbBudgetPaused || document.hidden) return;
        if (v.paused) go();
      }, 40);
    });
    v.addEventListener('stalled', go);
    v.addEventListener('suspend', function () { if (v.paused && !v._nwsbBudgetPaused) go(); });
  }

  function mount(v) {
    var src = v.getAttribute(STASH);
    if (!src || v.getAttribute('src') === src) {
      try {
        if (v.preload === 'none' || !v.preload) {
          v.preload = 'auto';
          v.setAttribute('preload', 'auto');
        }
      } catch (e) {}
      return;
    }
    mine = true;
    v.setAttribute('src', src);
    try {
      v.preload = 'auto';
      v.setAttribute('preload', 'auto');
    } catch (e) {}
    mine = false;
    try { v.load(); } catch (e) {}
  }

  function unmount(v) {
    /* Capacitor reads bundled media from the app package. Releasing src on
       every scroll-out makes Android reopen the file and show a black frame
       when the user scrolls back. Keep it mounted once loaded in WebView. */
    if (IS_WEBVIEW) return;
    /* Feature films (player bg, orb, login, progress) must stay loaded —
       yanking src is what made them take forever to come back. */
    if (isFeature(v)) return;
    var cur = v.getAttribute('src');
    if (!cur) return;
    v.setAttribute(STASH, cur);
    try { v.pause(); } catch (e) {}
    mine = true;
    v.removeAttribute('src');
    mine = false;
    /* the release. Without this the element holds its buffers. */
    try { v.load(); } catch (e) {}
  }

  /* One viewport of margin on each side: by the time a section is scrolled
     to, its clip has been mounted for a screen's worth of travel. */
  var mountIo = ('IntersectionObserver' in window) ? new IntersectionObserver(function (entries) {
    entries.forEach(function (e) {
      if (e.isIntersecting) { near.add(e.target); mount(e.target); }
      else { near.delete(e.target); unmount(e.target); }
    });
    queue();
  }, { rootMargin: '100% 0px 100% 0px', threshold: 0 }) : null;

  /* ── The stash stays authoritative ────────────────────────────────
     A dozen other files in this app set a clip's src by hand: the video
     banners re-run their placement pass three times after load, the
     coupon strip picks a new clip, the reader swaps the film behind it.
     Every one of those writes would put a source back on an element that
     is nowhere near the screen, and the observer would not undo it —
     an IntersectionObserver only speaks when something crosses, and
     nothing crossed.

     So the writes are watched. Off screen, an external src is taken as
     the new stashed value and lifted straight back off: the element is
     still empty, and what it will mount later is what that file asked
     for. On screen, the write is simply let through and recorded. No
     other file needs to know this is happening. */
  var srcWatch = ('MutationObserver' in window) ? new MutationObserver(function (muts) {
    if (mine) return;
    muts.forEach(function (m) {
      var v = m.target;
      var cur = v.getAttribute('src');
      if (!cur) return;
      /* Keep externally assigned sources live. Removing them while a Store
         banner is being injected leaves a black video box in WebView. */
      v.setAttribute(STASH, cur);
      poster(v);
    });
  }) : null;

  function manageable(v) {
    if (v.id === 'splashVid') return false;
    if (v.classList.contains('nwsb-sub-tv-video')) return false;
    if (v.id === 'chatCallRemoteVideo' || v.id === 'chatCallLocalVideo') return false;
    if (v.querySelector('source')) return false;   /* <source> children: not ours to move */
    /* The practice player and the word player are driven by a person, not
       by scrolling — a clip someone pressed play on is not decoration. */
    if (v.classList.contains('lgp-video')) return false;
    return true;
  }

  /* ── A poster is what unmounting costs ───────────────────────────
     Taking the source off an idle clip means the element has nothing to
     paint until it comes back, and a video with nothing to paint is a
     hole in the page. The poster is what fills it — the clip's own first
     frame, so what is on screen while it is unmounted is what would have
     been on screen anyway.

     Rather than write a poster on to a hundred tags across a dozen files
     — half of which are template strings built at runtime — the frame is
     worked out from the source, which is the only thing that decides
     which frame it is:

       ./assets/video/NAME.mp4?v=2  →  ./assets/store/nowssb-store-mark.png
       r2 /video/upload/…/NAME.mp4  →  /image/upload/…/f_auto/…/NAME.jpg

     Every local clip has a -poster.webp beside it. R2 renders the
     first frame of any video it holds at the image URL for it, which is
     where the handful of posters already in the markup point. If either
     ever misses, the element paints nothing — which is exactly what it
     did before there were posters at all. */
  function posterFor(src) {
    if (!src) return '';
    var clean = src.split('#')[0].split('?')[0];
    if (/assets\/video\/[^/]+\.mp4$/i.test(clean)) return clean.replace(/\.mp4$/i, '-poster.webp');
    return '';
  }

  var POSMARK = 'data-nwsb-pos';

  function poster(v) {
    /* A poster written here is marked, so that when another file swaps the
       clip — the coupon strip picks a new one, the reader changes the film
       — the frame under it can be swapped too. A poster that came with the
       markup is left alone: someone chose that one. */
    if (v.getAttribute('poster') && !v.getAttribute(POSMARK)) return;
    var p = posterFor(v.getAttribute('src') || v.getAttribute(STASH) ||
                      (v.querySelector('source[src]') || {}).src || '');
    if (!p) return;
    if (v.getAttribute('poster') === p) return;
    v.setAttribute('poster', p);
    v.setAttribute(POSMARK, '1');
  }

  function track() {
    document.querySelectorAll('video').forEach(function (v) {
      /* Fashion Plus owns one fixed film that deliberately sits outside the
         active page/menu stacking context. It is not decoration inside a
         screen, so the normal top-layer/decoder budget must never pause or
         unmount it when navigation changes. */
      if (v.id === 'fpBgVideo' || v.id === 'fpPageVid') return;
      /* The frame goes on FIRST, and on every clip — including the ones
         this file does not otherwise manage. The hero rail owns its own
         cells and fills them in later, from a file that may well have run
         before this one; asking on each pass costs an attribute read and
         means a cell gets its picture whenever its clip turns up, rather
         than only if the load order happened to work out. */
      poster(v);
      if (v.getAttribute(MARK)) return;
      if (!hasStaticSource(v)) return;          // live call stream — never touch
      v.setAttribute(MARK, '1');
      tracked.push(v);
      if (io) io.observe(v);
      /* Mount only clips near the viewport. Releasing the src from distant
         videos is the important memory fix: an idle video must not retain a
         demuxer, frame buffer, and decoder in WebView. */
      armLoop(v);
      if (mountIo && manageable(v)) {
        var initialSrc = v.getAttribute('src');
        if (initialSrc && !v.getAttribute(STASH)) {
          v.setAttribute(STASH, initialSrc);
          poster(v);
          /* Keep feature clips mounted + preloading from first paint. */
          if (isFeature(v)) {
            try {
              v.preload = 'auto';
              v.setAttribute('preload', 'auto');
            } catch (e) {}
            near.add(v);
          } else if (!near.has(v)) {
            mine = true;
            v.removeAttribute('src');
            mine = false;
            try { v.load(); } catch (e) {}
          }
        }
        mountIo.observe(v);
      }
      if (srcWatch) srcWatch.observe(v, { attributes: true, attributeFilter: ['src'] });
    });
  }

  /* Nothing decodes underneath the start animation.
     This controller runs up to MAX_PLAYING videos at once, and while the
     splash is up the screens behind it still look "shown" to it — so the
     start animation was competing with four other decoders for the exact
     five seconds it is the only thing anyone can see. It waits now, the
     same way the pre-warmer above does. */
  (function () {
    var go = function () { queue(); };
    if (typeof window.nwsbSplashWait === 'function') window.nwsbSplashWait(go);
    else go();
  })();

  function apply() {
    if (document.hidden) return;
    if (window._nwsbSplashOver === false) return;
    var live = [];
    for (var i = tracked.length - 1; i >= 0; i--) {
      var v = tracked[i];
      if (!v.isConnected) { tracked.splice(i, 1); continue; }
      /* Only clips that are actually in the viewport (or feature films that
         own their screen) compete to play. Fully off-screen clips pause —
         that is the only pause rule. Pausing on-screen siblings to fit a
         tiny budget made the UI look like a single video. */
      var inView = !io || onScreen.has(v) || isFeature(v);
      if (shown(v) && inView) live.push(v);
    }
    var PRIORITY = '.hero-bg-vid, .qa-tv-vid, .fpv-video, .gsel-bg-vid, ' +
                   '.slm-head-vid, .feat-bgvid, .rd-hub-bgvid, .fp-page-vid, ' +
                   '.wsg-bgvid, .lgp-info-video, .lgp-page-bg-video, ' +
                   '.lgp-actions-tab-vid, .lgp-wa-vid, .orb-video, ' +
                   '.lg-phone-vid, .mp-loading-video, .nwsb-sub-tv-video, #videoScrollBg, ' +
                   '#videoBg, #videoBg2, .splash-bg-video';
    function prio(v) { return v.matches && v.matches(PRIORITY) ? 0 : 1; }
    /* Soft ceiling only for pathological overlap. Prefer features, then
       nearest-to-middle; never pause an ordinary on-screen set under ~24. */
    if (live.length > MAX_PLAYING) {
      var mid = (window.innerHeight || 800) / 2;
      live.sort(function (a, b) {
        var pa = prio(a), pb = prio(b);
        if (pa !== pb) return pa - pb;
        var ra = a.getBoundingClientRect(), rb = b.getBoundingClientRect();
        return Math.abs((ra.top + ra.bottom) / 2 - mid) - Math.abs((rb.top + rb.bottom) / 2 - mid);
      });
    }
    var play = live.slice(0, MAX_PLAYING);
    var playSet = new Set(play);
    tracked.forEach(function (v) {
      if (!playSet.has(v)) {
        if (!v.paused) {
          v._nwsbBudgetPaused = true;
          try { v.pause(); } catch (e) {}
          autoPaused.add(v);
        }
        return;
      }
      v._nwsbBudgetPaused = false;
      if (manageable(v) && (near.has(v) || isFeature(v))) mount(v);
      armLoop(v);
      if (!v.classList.contains('lgp-video')) {
        autoPaused.delete(v);
        try {
          v.muted = true; v.defaultMuted = true; v.loop = true; v.playsInline = true;
          v.setAttribute('muted', ''); v.setAttribute('loop', '');
          v.setAttribute('playsinline', ''); v.setAttribute('webkit-playsinline', '');
          v.preload = 'auto'; v.setAttribute('preload', 'auto');
          v.setAttribute('autoplay', '');
        } catch (e2) {}
        if (v.paused || (v.ended && v.loop)) {
          if (v.ended) { try { v.currentTime = 0; } catch (e3) {} }
          var pr = v.play(); if (pr && pr.catch) pr.catch(function () {});
        }
      }
    });
  }

  var queued = false;
  var queueTimer = 0;
  function queue() {
    if (queued) return;
    queued = true;
    /* Debounce heavy track/apply under rapid scroll: one rAF + 48ms settle
       so we do not re-rank on every scroll event while the finger moves. */
    requestAnimationFrame(function () {
      if (queueTimer) clearTimeout(queueTimer);
      queueTimer = setTimeout(function () {
        queued = false;
        queueTimer = 0;
        track();
        apply();
      }, 48);
    });
  }
  window.nwsbVideoRefresh = queue;
  /* For the files that own their own clips and are therefore never tracked
     here — the hero rail sets and clears its cells by hand. They still want
     the frame under the clip while it has none. */
  window.nwsbVideoPoster = poster;

  if ('MutationObserver' in window) {
    /* A class change can change what is shown, so the cache is dropped and
       the pass re-runs. childList catches videos injected after load. */
    new MutationObserver(function (muts) {
      var classChanged = false, added = false;
      muts.forEach(function (m) {
        if (m.type === 'attributes') classChanged = true;
        else if (m.addedNodes && m.addedNodes.length) added = true;
      });
      if (classChanged) shownCache = new WeakMap();
      if (classChanged || added) queue();
    }).observe(document.documentElement, {
      attributes: true, attributeFilter: ['class'], childList: true, subtree: true
    });
  }

  /* Scrolling no longer measures anything — the observer already knows what
     moved in and out. This only re-ranks which of them get the decoders. */
  document.addEventListener('scroll', queue, { capture: true, passive: true });
  window.addEventListener('resize', function () { shownCache = new WeakMap(); queue(); }, { passive: true });

  document.addEventListener('visibilitychange', function () {
    if (document.hidden) {
      tracked.forEach(function (v) {
        if (!v.paused) {
          v._nwsbBudgetPaused = true;
          try { v.pause(); } catch (e) {}
          autoPaused.add(v);
        }
      });
    } else {
      tracked.forEach(function (v) {
        if (!v || !v.isConnected) return;
        v._nwsbBudgetPaused = false;
        armLoop(v);
      });
      queue();
    }
  });

  /* Fast keep-alive: WebView occasionally pauses muted loops without an
     ended event; a 1.2s pass restarts them without layout thrash. */
  setInterval(queue, 1200);
  queue();
})();
