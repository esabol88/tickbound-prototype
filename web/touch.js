// Touch controls for the web build: buttons over the game that press its keys.
// The game itself is untouched: a tap on the game is a mouse click, and these buttons send key presses.
(function () {
  var CODES = {
    ArrowUp: 38, ArrowDown: 40, ArrowLeft: 37, ArrowRight: 39, ' ': 32, Enter: 13, Escape: 27, Tab: 9,
    Backspace: 8, '.': 190, F1: 112, F2: 113, F3: 114, F4: 115, F5: 116
  };
  var CODE_NAMES = { ' ': 'Space', '.': 'Period' };
  function keyCode(k) { return CODES[k] || (k.length === 1 ? k.toUpperCase().charCodeAt(0) : 0); }
  function codeName(k) {
    if (CODE_NAMES[k]) return CODE_NAMES[k];
    if (/^[a-z]$/.test(k)) return 'Key' + k.toUpperCase();
    if (/^[0-9]$/.test(k)) return 'Digit' + k;
    return k;
  }
  function send(type, k) {
    var e = new KeyboardEvent(type, { key: k, code: codeName(k), bubbles: true, cancelable: true });
    var kc = keyCode(k);
    // The engine reads the old keyCode, which a made-up event leaves at 0 in some browsers.
    try { Object.defineProperty(e, 'keyCode', { get: function () { return kc; } }); } catch (x) {}
    try { Object.defineProperty(e, 'which', { get: function () { return kc; } }); } catch (x) {}
    document.dispatchEvent(e);
  }

  var css = [
    '#touch { position: fixed; inset: 0; pointer-events: none; z-index: 10; display: none; }',
    '#touch.on { display: block; }',
    '#touch button { pointer-events: auto; position: absolute; border: 2px solid #ebb85c88; border-radius: 10px;',
    '  background: #1c1530b0; color: #ede0c2; font: 600 14px system-ui, sans-serif; padding: 0; touch-action: none; }',
    '#touch button.down { background: #ebb85c; color: #120e23; }',
    '#touch .pad button { width: 50px; height: 50px; font-size: 20px; opacity: .7; }',
    '#touch .hide { display: none; }',
    '#keys { position: absolute; left: calc(env(safe-area-inset-left, 0px) + 70px); top: 6px; width: min(360px, 60vw); pointer-events: auto;',
    '  background: #120e23e8; border: 2px solid #ebb85c88; border-radius: 12px; padding: 6px; display: none;',
    '  grid-template-columns: repeat(6, 1fr); gap: 5px; }',
    '#keys.open { display: grid; }',
    '#keys button { position: static; height: 38px; font-size: 13px; }'
  ].join('\n');

  function btn(parent, label, key, style, cls) {
    var b = document.createElement('button');
    b.textContent = label;
    if (cls) b.className = cls;
    for (var s in style) b.style[s] = style[s];
    parent.appendChild(b);
    if (key) hold(b, key);
    return b;
  }
  // Press on touch, release on lift, so holding an arrow keeps walking.
  function hold(b, key) {
    var held = false;
    function down(e) { e.preventDefault(); e.stopPropagation(); if (held) return; held = true; b.classList.add('down'); send('keydown', key); }
    function up(e) { if (e) { e.preventDefault(); e.stopPropagation(); } if (!held) return; held = false; b.classList.remove('down'); send('keyup', key); }
    b.addEventListener('pointerdown', function (e) { b.setPointerCapture && b.setPointerCapture(e.pointerId); down(e); });
    b.addEventListener('pointerup', up);
    b.addEventListener('pointercancel', up);
    b.addEventListener('lostpointercapture', function () { up(); });
  }

  function build() {
    var st = document.createElement('style'); st.textContent = css; document.head.appendChild(st);
    var root = document.createElement('div'); root.id = 'touch'; document.body.appendChild(root);

    // Arrows, bottom left.
    var pad = document.createElement('div'); pad.className = 'pad'; root.appendChild(pad);
    var L = 'calc(env(safe-area-inset-left, 0px) + 8px)';
    btn(pad, '▲', 'ArrowUp', { left: 'calc(' + L + ' + 54px)', bottom: '114px' });
    btn(pad, '◀', 'ArrowLeft', { left: L, bottom: '60px' });
    btn(pad, '▶', 'ArrowRight', { left: 'calc(' + L + ' + 108px)', bottom: '60px' });
    btn(pad, '▼', 'ArrowDown', { left: 'calc(' + L + ' + 54px)', bottom: '6px' });

    // The keys used most, bottom right.
    var R = 'calc(env(safe-area-inset-right, 0px) + 8px)';
    btn(root, 'Space', ' ', { right: R, bottom: '6px', width: '64px', height: '56px' }, 'act');
    btn(root, 'Enter', 'Enter', { right: R, bottom: '68px', width: '64px', height: '48px' }, 'act');
    btn(root, 'Esc', 'Escape', { right: R, bottom: '122px', width: '64px', height: '40px' }, 'act');

    // Everything else in a panel, top right.
    var keys = document.createElement('div'); keys.id = 'keys'; root.appendChild(keys);
    ['a', 's', 'm', 'f', 'o', 't', 'i', 'c', 'r', 'e', 'q', 'x', 'v', 'w', 'd', 'Tab', '.', 'Backspace',
     '1', '2', '3', '4', '5', '6', 'F1', 'F2', 'F3', 'F4', 'F5'].forEach(function (k) {
      var label = k === 'Backspace' ? '⌫' : k === '.' ? '. wait' : k.length === 1 ? k.toUpperCase() : k;
      btn(keys, label, k, {});
    });
    // The small buttons sit in the strip left of the game, top to bottom.
    var kb = btn(root, 'Keys', null, { left: L, top: '6px', width: '58px', height: '36px' });
    kb.addEventListener('pointerdown', function (e) { e.preventDefault(); keys.classList.toggle('open'); kb.classList.toggle('down'); });

    // Hide or show the arrows (the game also walks where you tap).
    var pb = btn(root, 'Arrows', null, { left: L, top: '48px', width: '58px', height: '36px' });
    pb.addEventListener('pointerdown', function (e) {
      e.preventDefault();
      pad.classList.toggle('hide');
      try { localStorage.setItem('scyld.pad', pad.classList.contains('hide') ? '0' : '1'); } catch (x) {}
    });
    // Hidden at first: a tap walks and picks on its own, and the arrows would cover the war board's roster.
    var padOn = false;
    try { padOn = localStorage.getItem('scyld.pad') === '1'; } catch (x) {}
    if (!padOn) pad.classList.add('hide');

    // Full screen, where the browser allows it (not on iPhone).
    var el = document.documentElement;
    var fs = el.requestFullscreen || el.webkitRequestFullscreen;
    if (fs) {
      var fb = btn(root, '⛶', null, { left: L, top: '90px', width: '58px', height: '36px' });
      fb.addEventListener('pointerdown', function (e) {
        e.preventDefault();
        if (document.fullscreenElement || document.webkitFullscreenElement) {
          (document.exitFullscreen || document.webkitExitFullscreen).call(document);
        } else {
          var pr = fs.call(el); if (pr && pr.catch) pr.catch(function () {});
          try { screen.orientation.lock('landscape').catch(function () {}); } catch (x) {}
        }
      });
    }
    return root;
  }

  var root = null;
  var touchy = ('ontouchstart' in window) || navigator.maxTouchPoints > 0 || /[?&]touch=1/.test(location.search);
  window.ScyldTouch = {
    send: send,
    show: function () {
      if (!touchy || /[?&]touch=0/.test(location.search)) return;
      if (!root) root = build();
      root.classList.add('on');
    }
  };
})();
