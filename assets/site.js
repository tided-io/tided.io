/* TIDED shared chrome: one colour theme for the whole site, and a bar and a
   strip that show where the reader is.
   Loaded in <head>, so a stored choice applies before the first paint. The
   header's theme button steps from the system setting to the other theme,
   then to the system's own theme as a fixed choice, then back to the system
   setting, so the first click on an untouched button always changes what the
   visitor sees. The choice is kept in localStorage and every page reads it.
   Pages that draw their own canvas (compare, map) ask tidedTheme which theme
   is in effect and listen for a change. */
(function () {
  var root = document.documentElement, key = 'tided-theme', subs = [];
  var mq = window.matchMedia ? window.matchMedia('(prefers-color-scheme: dark)') : null;

  function stored() {
    try { var v = localStorage.getItem(key); return v === 'light' || v === 'dark' ? v : null; } catch (e) { return null; }
  }
  function choice() { return root.getAttribute('data-theme'); }          // 'light', 'dark' or null for system
  function system() { return mq && mq.matches ? 'dark' : 'light'; }
  function effective() { return choice() || system(); }
  function apply(v) { if (v) root.setAttribute('data-theme', v); else root.removeAttribute('data-theme'); }
  function paint() {
    var b = document.getElementById('theme'), l = document.getElementById('theme-label');
    if (!b || !l) return;
    var t = choice() || 'system';
    l.textContent = t;
    b.setAttribute('aria-label', 'Colour theme: ' + t + '. Activate to change.');
  }
  // A phone's browser colours its own bar after the page's theme-color tags, one for each system
  // setting. A theme chosen here puts the matching tag in force and rests the other.
  var tints = null;
  function tint() {
    tints = tints || [].map.call(document.querySelectorAll('meta[name="theme-color"]'), function (m) { return { tag: m, media: m.getAttribute('media') || '' }; });
    tints.forEach(function (t) { t.tag.setAttribute('media', !choice() ? t.media : t.media.indexOf(choice()) > 0 ? 'all' : 'not all'); });
  }
  function emit() { var e = effective(); subs.forEach(function (f) { f(e); }); }
  function set(v) {
    apply(v === 'light' || v === 'dark' ? v : null);
    try { if (choice()) localStorage.setItem(key, choice()); else localStorage.removeItem(key); } catch (e) {}
    paint(); tint(); emit();
  }

  apply(stored());
  // Inside a frame the page is a figure in another page and shows no chrome of its own.
  var framed = false;
  try { framed = window.self !== window.top; } catch (e) { framed = true; }
  if (framed) root.classList.add('framed');

  if (mq) {
    var onSystem = function () { if (!choice()) emit(); };
    if (mq.addEventListener) mq.addEventListener('change', onSystem); else if (mq.addListener) mq.addListener(onSystem);
  }

  window.tidedTheme = { effective: effective, set: set, onChange: function (f) { subs.push(f); } };

  document.addEventListener('DOMContentLoaded', function () {
    var b = document.getElementById('theme');
    tint();
    if (!b) return;
    b.hidden = false; paint();
    b.addEventListener('click', function () {
      var c = choice(), own = system(), other = own === 'dark' ? 'light' : 'dark';
      set(!c ? other : c === other ? own : null);
    });
  });

  // The bar and the strip stay on screen (site.css), so the mark on the current link follows the
  // reader: a link to a section of this page is marked while that section is being read, and the
  // page's own link otherwise. Without this script the page's own link stays marked.
  function follow(nav) {
    var own = nav.querySelector('a[aria-current]'), now = own, places = [];
    var ownMark = own && own.getAttribute('aria-current');
    [].forEach.call(nav.querySelectorAll('a[href*="#"]'), function (a) {
      if (a.origin !== location.origin || a.pathname !== location.pathname) return;
      var t = document.getElementById(a.hash.slice(1)), section = t && t.closest('section');
      if (section) places.push({ link: a, section: section });
    });
    // The strip scrolls sideways on a narrow screen. A link that is cut off, or that sits under the
    // strip's faded ends (20px and 40px, site.css), moves to the middle.
    function show(link) {
      var b = nav.getBoundingClientRect(), r = link.getBoundingClientRect();
      if (r.left < b.left + 20 || r.right > b.right - 40) nav.scrollLeft += r.left + r.width / 2 - b.left - b.width / 2;
    }
    nav.addEventListener('focusin', function (e) { if (e.target.matches(':focus-visible')) show(e.target); });
    if (own) show(own);
    if (!own || !places.length) return function () {};
    return function (section) {
      var to = own;
      places.forEach(function (p) { if (p.section === section) to = p.link; });
      if (to === now) return;
      now.removeAttribute('aria-current');
      now = to;
      now.setAttribute('aria-current', now === own ? ownMark : 'location');
      show(now);
    };
  }

  document.addEventListener('DOMContentLoaded', function () {
    if (framed) return;
    var navs = [].slice.call(document.querySelectorAll('.gnav-links, .osbar-in')), bar = navs[navs.length - 1];
    if (!bar) return;
    var marks = navs.map(follow), sections = [].slice.call(document.querySelectorAll('main section[id]')), queued = false;
    // The section being read is the last one whose top has passed a line a third of the way down.
    // At the top of the page there is none yet, however tall the window is.
    function read() {
      queued = false;
      var top = bar.getBoundingClientRect().bottom, line = top + (window.innerHeight - top) / 3, section = null;
      if (window.pageYOffset > 4) sections.forEach(function (s) { if (s.getBoundingClientRect().top <= line) section = s; });
      marks.forEach(function (m) { m(section); });
    }
    function queue() { if (!queued) { queued = true; requestAnimationFrame(read); } }
    if (sections.length) {
      window.addEventListener('scroll', queue, { passive: true });
      window.addEventListener('resize', queue);
      read();
    }

    // A link to the page the reader is already on goes back to its top, without loading it again.
    document.addEventListener('click', function (e) {
      var a = e.target.closest && e.target.closest('.gnav a, .osbar a, .gfoot a');
      if (!a || e.defaultPrevented || e.button || e.metaKey || e.ctrlKey || e.shiftKey || e.altKey) return;
      if (a.origin !== location.origin || a.pathname !== location.pathname || a.search !== location.search || a.hash) return;
      e.preventDefault();
      if (location.hash) history.pushState(null, '', a.href);
      window.scrollTo(0, 0);
    });
  });
})();
