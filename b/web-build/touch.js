// Touch controls for the web build.
// The game uses LÖVE's own touch events for movement and interaction.
// This file keeps a keyboard-event dispatcher for use by other scripts if needed.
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
    try { Object.defineProperty(e, 'keyCode', { get: function () { return kc; } }); } catch (x) {}
    try { Object.defineProperty(e, 'which', { get: function () { return kc; } }); } catch (x) {}
    document.dispatchEvent(e);
  }

  window.ScyldTouch = { send: send, show: function () {} };
})();
