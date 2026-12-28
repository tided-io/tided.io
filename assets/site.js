/* TIDED shared chrome: one colour theme for the whole site.
   Loaded in <head>, so a stored choice applies before the first paint. The
   header's theme button steps from the system setting to the other theme,
   then to the system's own theme as a fixed choice, then back to the system
   setting, so the first click always changes what the visitor sees. The
   choice is kept in localStorage and every page reads it. Pages that draw their own canvas
   (compare, map) ask tidedTheme which theme is in effect and listen for a
   change. */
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
  function emit() { var e = effective(); subs.forEach(function (f) { f(e); }); }
  function set(v) {
    apply(v === 'light' || v === 'dark' ? v : null);
    try { if (choice()) localStorage.setItem(key, choice()); else localStorage.removeItem(key); } catch (e) {}
    paint(); emit();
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
    if (!b) return;
    b.hidden = false; paint();
    b.addEventListener('click', function () {
      var c = choice(), own = system(), other = own === 'dark' ? 'light' : 'dark';
      set(!c ? other : c === other ? own : null);
    });
  });
})();
