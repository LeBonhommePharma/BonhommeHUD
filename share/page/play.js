// The page works without this script: both lines, all the words, one still screen. With it: the line for this computer, Copy, and the screen you can play with.
// Nothing is sent. Only your choice of day or night is kept, in this browser.
(function () {
  'use strict';
  var d = document, root = d.documentElement, $ = function (id) { return d.getElementById(id); };
  root.classList.add('js');
  function el(tag, cls, text) { var e = d.createElement(tag); if (cls) e.className = cls; if (text != null) e.textContent = text; return e; }
  function icon(name) { var s = d.createElementNS('http://www.w3.org/2000/svg', 'svg'), u = d.createElementNS('http://www.w3.org/2000/svg', 'use'); u.setAttribute('href', '#' + name); s.appendChild(u); return s; }
  function say(text) { $('said').textContent = ''; setTimeout(function () { $('said').textContent = text; }, 30); }

  /* ---- the line for this computer ---- */
  var named = navigator.userAgentData && navigator.userAgentData.platform || navigator.platform || '', agent = navigator.userAgent || '';
  var phone = /iPhone|iPad|iPod|Android/.test(agent) || /Mac/.test(named) && navigator.maxTouchPoints > 1;      // an iPad calls itself a Mac
  var mine = phone ? null : /^mac/i.test(named) ? 'mac' : /^win/i.test(named) ? 'win' : null, other = $('other');
  if (phone) {
    $('phone').hidden = false; $('mac').hidden = $('win').hidden = true;
    other.textContent = 'Show the lines'; other.hidden = false;
    other.onclick = function () { $('mac').hidden = $('win').hidden = false; other.hidden = true; };
  } else if (mine) {
    var rest = mine === 'mac' ? 'win' : 'mac', show = function () {
      $(mine).hidden = false; $(rest).hidden = true; other.hidden = false;
      other.textContent = rest === 'win' ? 'Show the line for Windows' : 'Show the line for a Mac';
    };
    show(); other.onclick = function () { var was = mine; mine = rest; rest = was; show(); };
  }
  Array.prototype.forEach.call(d.querySelectorAll('.copy'), function (b) {
    var code = b.previousElementSibling;
    b.hidden = false;
    function tell(text) { b.textContent = text; say(text); setTimeout(function () { b.textContent = 'Copy'; }, 2500); }
    function byHand() { getSelection().selectAllChildren(code); tell(/^mac/i.test(named) ? 'Press \u2318C' : 'Press Ctrl C'); }
    b.onclick = function () {
      if (!navigator.clipboard) return byHand();
      navigator.clipboard.writeText(code.textContent).then(function () { tell('Copied'); }, byHand);
    };
  });

  /* ---- day and night: the site's own choice, kept under its own name ---- */
  var sun = $('sun'), system = matchMedia('(prefers-color-scheme: light)');
  function kept() { try { var t = localStorage.getItem('lbp-theme'); return t === 'light' || t === 'dark' ? t : null; } catch (e) { return null; } }
  function light(t) { root.setAttribute('data-theme', t); sun.setAttribute('aria-checked', String(t === 'light')); }
  light(root.getAttribute('data-theme') || 'dark');
  sun.onclick = function () { var t = root.getAttribute('data-theme') === 'light' ? 'dark' : 'light'; root.classList.add('both'); light(t); try { localStorage.setItem('lbp-theme', t); } catch (e) {} };
  system.addEventListener('change', function () { if (!kept()) light(system.matches ? 'light' : 'dark'); });
  addEventListener('storage', function (e) { if (e.key === 'lbp-theme' && kept()) light(kept()); });
  ['pointerenter', 'focus'].forEach(function (n) { sun.addEventListener(n, function () { root.classList.add('both'); }, { once: true }); });      // the other sky loads when you reach for it

  /* ---- who is who ---- */
  // [name, spell on the cast bar, what swings, school of what they throw at you, what fills the second bar]
  var CLASS = [['Druid', 'Healing Touch', 'Main Hand', 'nature'], ['Warrior', '', 'Main Hand', 'physical', 'rage'], ['Rogue', '', 'Main Hand', 'physical', 'energy'], ['Shaman', 'Lightning Bolt', 'Main Hand', 'nature'], ['Paladin', 'Holy Light', 'Main Hand', 'holy'],
    ['Hunter', 'Aimed Shot', 'Ranged', 'physical'], ['Mage', 'Frostbolt', 'Wand', 'frost'], ['Warlock', 'Shadow Bolt', 'Wand', 'shadow'], ['Priest', 'Mind Blast', 'Wand', 'shadow']];
  // colour of the number, and of its edge: Text.lua. physical is a weapon's plain swing, ability its other hits; heal has the edge of holy, mend of nature. gameSpell and gameBlow are the game's own two
  var SCHOOL = @@SCHOOLS@@;
  var film = $('film'), stage = $('stage'), still = matchMedia('(prefers-reduced-motion: reduce)');
  var ch = 0, you = 8, foe = 0, life = 621, LIFE = 874;
  var FAR = { game: '@@FAR@@', elvui: '@@MID@@', bhud: '@@NEAR@@' }, by = 'bhud', off = function () { return by !== 'bhud'; };      // whose screen: the game's, ElvUI's out of the box, or this one

  function row(id, chosen, pick) {
    CLASS.forEach(function (c, i) {
      var l = el('label'), r = el('input'), m = el('span', 'mini');
      r.type = 'radio'; r.name = id; r.checked = i === chosen; r.setAttribute('aria-label', c[0]);
      r.onchange = function () { pick(i); }; l.title = c[0]; l.style.setProperty('--c', 'var(--' + c[0].toLowerCase() + ')');
      m.appendChild(icon('pill')); l.appendChild(r); l.appendChild(m); $(id).appendChild(l);
    });
  }
  function dress(i, keep) {
    if (!keep) you = i;
    var c = CLASS[i];
    stage.style.setProperty('--you', 'var(--' + c[0].toLowerCase() + ')');
    $('own').lastElementChild.style.setProperty('--f', 'var(--' + (c[4] || 'mana') + ')');
    $('you-name').textContent = c[0]; $('swing-name').textContent = c[2]; $('cast-name').textContent = c[1]; $('under').style.opacity = c[1] ? '' : 0;
  }
  function walk(i) { foe = i; stage.style.setProperty('--foe', 'var(--' + CLASS[i][0].toLowerCase() + ')'); $('them-name').textContent = CLASS[i][0]; $('foe-name').textContent = 'Some ' + CLASS[i][0]; clues(); }

  /* ---- the level rule: the game's own (GetDifficultyColor), and what ElvUI makes of a level it is not told ---- */
  var OWN = 18;
  function trivial(l) { return l <= 5 ? 0 : l <= 39 ? l - 5 - Math.floor(l / 10) : l <= 59 ? l - 1 - Math.floor(l / 5) : l - 9; }      // the highest level that is grey to you
  function colour(l) { var by = l - OWN; return by >= 5 ? 'run' : by >= 3 ? 'hard' : by >= -2 ? 'fair' : l > trivial(OWN) ? 'easy' : 'grey'; }
  function told(l) { return l - OWN < 10; }
  function bhud(l) { return told(l) ? colour(l) : 'run'; }
  function elvui(l) { var c = told(l) ? colour(l) : 'grey'; return c === 'fair' ? 'elvfair' : c; }
    function look() {
    var l = +$('level').value, rule = by === 'elvui' ? elvui : bhud, big = $('lv-big'), elv = $('lv-elv'), own = $('lv-game'), text = told(l) ? String(l) : '??';
    [[big, bhud(l)], [elv, elvui(l)], [own, bhud(l)]].forEach(function (p) { p[0].style.setProperty('--k', 'var(--' + p[1] + ')'); p[0].lastElementChild.textContent = p[0] === own && !told(l) ? '' : text; });
    [big, own].forEach(function (e) { e.firstElementChild.style.display = told(l) ? 'none' : ''; });
    Array.prototype.forEach.call($('ticks').children, function (t, i) { t.style.setProperty('--k', 'var(--' + rule(i + 1) + ')'); t.className = i + 1 === l ? 'here' : ''; });
    $('level').setAttribute('aria-valuetext', 'Level ' + l + ', ' + (told(l) ? 'shown as ' + l : by === 'game' ? 'shown as a skull' : by === 'elvui' ? 'shown as two grey question marks' : 'shown as a skull and two red question marks'));
    clue('level', told(l) ? 'Level ' + l : by === 'game' ? 'Skull' : by === 'elvui' ? 'Grey ??' : 'Skull, ??', 'var(--' + rule(l) + ')');
  }

  /* ---- six clues, each said as this screen says it. Press one and the screen keeps that one alone ---- */
  var CLUES = [['class', 'Their class'], ['level', 'Their level'], ['power', 'Health, mana'], ['on', 'On you'], ['ready', 'Ready'], ['hits', 'Hitting you']], cells = {}, held = '';
  function clue(id, text, colour) { var c = cells[id]; if (c.lastElementChild.textContent !== text) c.lastElementChild.textContent = text; c.style.setProperty('--k', colour); }
  function spot(id) { if (id) stage.setAttribute('data-look', id); else stage.removeAttribute('data-look'); }
  function hold(id) { held = held === id ? '' : id; Object.keys(cells).forEach(function (k) { cells[k].setAttribute('aria-pressed', String(k === held)); }); spot(held); }
  CLUES.forEach(function (c) {
    var b = el('button'); b.type = 'button'; b.setAttribute('aria-pressed', 'false'); b.appendChild(el('small', '', c[1])); b.appendChild(el('b')); cells[c[0]] = b;
    b.onclick = function () { hold(c[0]); }; b.addEventListener('pointerenter', function (e) { if (e.pointerType === 'mouse') spot(c[0]); }); b.addEventListener('pointerleave', function () { spot(held); });
    $('clues').appendChild(b);
  });
  function clues() {
    var school = CLASS[foe][3], blow = school === 'physical';
    clue('class', CLASS[foe][0], 'var(--foe)');
    clue('power', $('hp-share').textContent + ', 82%', by === 'game' ? 'var(--stock)' : by === 'elvui' ? 'var(--elv)' : 'var(--you)');
    clue('on', 'Shield, curse', 'var(--gold)');
    clue('ready', '5 of 6', 'var(--mint)');
    clue('hits', off() ? 'Not said' : blow ? 'Weapons' : school.charAt(0).toUpperCase() + school.slice(1), off() ? 'transparent' : SCHOOL[school][blow ? 1 : 0]);
  }

  /* ---- numbers that land on you: sizes, places and times from Text.lua ---- */
  var box = $('hits-box'), slot = 0;
  /* the share of the climb that fits under the words above it, on whatever screen this is; with no room for the number itself there is none */
  function room(e, s) {
    var words = ch ? d.querySelector('.ch[data-n="' + ch + '"] .say') : $('install'), w = words.getBoundingClientRect(), h = box.getBoundingClientRect(), c = getComputedStyle(e), size = parseFloat(c.fontSize), unit = size / s / (parseFloat(c.getPropertyValue('--hitx')) || 1);
    if (w.right < h.left - 90 * unit || w.left > h.left + 90 * unit) return 1;
    return Math.max(0, Math.min(1, (h.top - w.bottom - size) / (136 * unit * parseFloat(c.getPropertyValue('--rise')))));
  }
  /* a number in the add-on's own letters: [width, outer line, holes] in thousandths of its height. Three times over each other: its edge, a black line, the number.
     Painted once, as a picture, because Safari paints anything else that moves anew at every step. A little finer than it is shown, for the moment a critical one is larger */
  var DIGIT = @@DIGITS@@, drawn = {};
  function shape(p) { return drawn[p] || (drawn[p] = new Path2D(p)); }
  function number(n, c, size) {
    var e = el('canvas'), k = size * 1.4 * Math.max(1, devicePixelRatio || 1) / 1000, wide = 420, tall = 1180, g = e.getContext('2d'), i;
    for (i = 0; i < n.length; i++) wide += DIGIT[n[i]][0];
    e.width = Math.ceil(wide * k); e.height = Math.ceil(tall * k); e.style.width = wide / 1000 + 'em'; e.style.height = tall / 1000 + 'em';
    g.lineJoin = 'round';
    [[c[1], 420], ['#000', 190], [c[0], 0]].forEach(function (l) {
      if (l[0] === 'transparent') return;
      g.fillStyle = g.strokeStyle = l[0]; g.lineWidth = l[1] || 1;
      for (var x = 210, i = 0; i < n.length; x += DIGIT[n[i++]][0]) { var o = DIGIT[n[i]]; g.setTransform(k, 0, 0, k, x * k, (tall / 2 + 360) * k); if (l[1]) { g.fill(shape(o[1])); g.stroke(shape(o[1])); } else g.fill(shape(o[1] + o[2])); }
    });
    return e;
  }
  function land(n, school, gain, crit) {
    if (off() && ch !== 2) return;
    var c = SCHOOL[off() ? gain ? 'gameHeal' : school === 'physical' ? 'gameBlow' : 'gameSpell' : school], e = el('span', 'hit'), side = gain ? 1 : -1, x = side * (48 + (slot++ % 3) * 14), u = 'calc(var(--u)*';
    e.setAttribute('data-n', n); e.setAttribute('data-c', c); e.style.setProperty('--s', crit ? 26 : 18);
    box.appendChild(e); while (box.children.length > 9) box.removeChild(box.firstChild);
    var k = room(e, crit ? 26 : 18); if (!k) { e.remove(); return; }
    e.appendChild(number(n, off() ? [c[0], 'transparent'] : c, parseFloat(getComputedStyle(e).fontSize)));
    var at = function (dx, y, s) { return 'translate(-50%,-50%) translate(' + u + 'var(--hx)*' + (x + dx) + '),' + u + 'var(--rise)*' + y * k + ')) scale(' + s + ')'; };
    if (!e.animate || still.matches) { e.style.transform = at(0, -20 - (slot % 3) * 26, 1); setTimeout(function () { e.remove(); }, 1900); return; }
    e.animate([{ transform: at(0, 20, crit ? 1.4 : 1), opacity: 1 }, { transform: at(0, 6, 1), opacity: 1, offset: .095 }, { transform: at(side * 8, -88, 1), opacity: 1, offset: .684 }, { transform: at(side * 12, -136, 1), opacity: 0 }], { duration: 1900 }).onfinish = function () { e.remove(); };
  }
  function health(v) { life = Math.max(1, Math.min(LIFE, Math.round(v))); $('hp').style.setProperty('--v', life / LIFE); $('hp-now').textContent = life; $('hp-share').textContent = Math.round(life / LIFE * 100) + '%';
    var s = life / LIFE, k = Math.max(0, 2 * s - 1), c = function (x) { return Math.round(255 * x); }; film.style.setProperty('--elv', 'rgb(' + [c(1 - .69 * k), c(s < .5 ? 2 * s : 1 - .69 * k), c(.31 * k)] + ')'); clues(); }      // ElvUI's own bar: grey when full, yellow at half, red at the end
  function hurt(n, school, crit) { land('-' + n, school, false, crit); health(life - n); }
  function weapon(i) { return CLASS[i][3] !== 'physical' ? CLASS[i][3] : CLASS[i][0] === 'Hunter' || turn % 2 ? 'ability' : 'physical'; }      // a hunter lands abilities alone: whether the game counts Auto Shot as a swing is not known yet
  function heal(n) { land('+' + n, CLASS[you][3] === 'nature' ? 'mend' : 'heal', true); health(life + n); }

  /* ---- the bars run on the browser's own animations, so nothing is drawn by hand; ten times a second the numbers follow. All of it stops when you can't see it ---- */
  var CAST = 2500, SWING = 1700, EVERY = 1600, now = 1500, last = 1500, seen = true, turn = 0, lastCast = 0, beat = 0, order = ['physical', 'holy', 'fire', 'nature', 'frost', 'shadow', 'arcane'], rain = ['ability'].concat(order);
  function run(id, ms) { var e = $(id); return e.animate ? e.animate([{ transform: 'translateX(-100%)' }, { transform: 'none' }], { duration: ms, iterations: Infinity }) : null; }
  var bars = still.matches ? [] : [run('cast', CAST), run('swing', SWING)].filter(Boolean);
  bars.forEach(function (a) { a.currentTime = now; a.pause(); });
  function tick() {
    now += 100;
    if (bars[0] && bars[0].currentTime != null) now = +bars[0].currentTime;
    var c = now % CAST, wait = 8000 - now % 8000;
    $('swing-t').textContent = ((SWING - now % SWING) / 1000).toFixed(1); $('cd').style.setProperty('--cd', 1 - wait / 8000); $('cd-t').textContent = Math.ceil(wait / 1000); $('buff-t').textContent = Math.ceil(30 - now / 1000 % 30); $('bad-t').textContent = Math.ceil(12 - now / 1000 % 12);
    if (c < lastCast && ch < 3) heal(96 + turn % 4 * 7);
    lastCast = c;
    if (now - last > EVERY && ch < 3) { last = now; turn++; hurt(turn % 5 ? 41 + turn * 17 % 38 : 124, ch === 2 ? rain[turn % 8] : weapon(foe), turn % 5 === 0); }
  }
  function wind() {
    var on = seen && !d.hidden && !still.matches;
    bars.forEach(function (a) { if (on) a.play(); else a.pause(); });
    if (on && !beat) beat = setInterval(tick, 100); else if (!on && beat) { clearInterval(beat); beat = 0; }
  }

  /* ---- know what to drink ---- */
  var DRINK = [['Healing Potion', 1, 320], ['Lesser Healing Potion', 2, 160], ['Minor Healing Potion', 1, 80]], bag;
  function fill() { bag = DRINK.map(function (p) { return p[1]; }); health(LIFE * .15); shelf(); }
  function next() { for (var i = 0; i < 3; i++) if (bag[i]) return i; return -1; }
  function shelf() {
    var n = next(), list = $('bag'), dead = off();
    list.textContent = '';
    DRINK.forEach(function (p, i) { var left = dead && i === 2 ? 0 : bag[i], li = el('li', left ? !dead && i === n ? 'next' : '' : 'gone'); li.appendChild(el('span', '', p[0])); li.appendChild(el('b', '', left)); list.appendChild(li); });
    $('potion').classList.toggle('dead', dead || n < 0);
    $('potion-now').textContent = dead ? DRINK[2][0] : n < 0 ? 'All gone' : DRINK[n][0];
    $('potion-next').textContent = dead ? '0 left on this button' : n < 0 ? 'Press to fill the bag again' : 'Press to drink';
  }
  $('potion').onclick = function () {
    if (off()) { say('Nothing happens. This button is empty.'); return; }
    var n = next();
    if (n < 0) { fill(); say('The bag is full again.'); return; }
    bag[n]--; heal(DRINK[n][2]); shelf(); say(DRINK[n][0] + ', ' + DRINK[n][2] + ' health. ' + (next() < 0 ? 'The bag is empty.' : 'Next: ' + DRINK[next()][0] + '.'));
  };

  /* ---- know who to bless: Might or Wisdom by class, you first, then the next one without (Bless.lua) ---- */
  var GROUP = [['you', 'Paladin', 'Might'], ['the warrior', 'Warrior', 'Might', -122, 14], ['the rogue', 'Rogue', 'Might', 122, 10], ['the mage', 'Mage', 'Wisdom', -196, -40], ['the priest', 'Priest', 'Wisdom', 196, -44]], has = [];
  GROUP.forEach(function (g, i) {
    if (!i) { g.e = $('me'); return; }
    var f = el('div', 'friend'), b = el('div', 'body'), m = el('div', 'miss'), k = el('span', 'icon');
    f.style.setProperty('--x', g[3]); f.style.setProperty('--y', g[4]); f.style.setProperty('--c', 'var(--' + g[1].toLowerCase() + ')');
    b.appendChild(icon('pill')); k.style.setProperty('--k', g[2] === 'Might' ? 'var(--paladin)' : 'var(--mana)'); k.appendChild(icon(g[2].toLowerCase())); m.appendChild(k);
    f.appendChild(b); f.appendChild(el('span', 'name t', g[1])); f.appendChild(m); $('friends').appendChild(f); g.e = f;
  });
  function lacks() { for (var i = 0; i < GROUP.length; i++) if (!has[i]) return i; return -1; }
  function group() {
    var n = lacks(), g = GROUP[n];
    GROUP.forEach(function (x, i) { x.e.classList.toggle('has', !!has[i]); });
    $('bless-now').textContent = off() ? 'Which one is missing it?' : g ? 'Blessing of ' + g[2] : 'Everyone has one';
    $('bless-next').textContent = off() ? 'Click each friend and look' : g ? 'Next press: ' + g[0] : 'Press to start over';
    $('blessing').classList.toggle('dead', off()); $('bless-icon').setAttribute('href', g && g[2] === 'Wisdom' ? '#wisdom' : '#might');
  }
  $('blessing').onclick = function () {
    if (off()) { say('The game does not say who is missing it.'); return; }
    var n = lacks();
    if (n < 0) { has = []; group(); say('Nobody is blessed.'); return; }
    has[n] = true; GROUP[n].e.classList.add('flash'); setTimeout(function () { GROUP[n].e.classList.remove('flash'); }, 450); group(); say('Blessing of ' + GROUP[n][2] + ' on ' + GROUP[n][0] + '.');
  };

  /* ---- where your eyes go with the bars where the game or ElvUI has them: from you to each thing you check ---- */
  function gaze() {
    var s = stage.getBoundingClientRect(), m = $('me').getBoundingClientRect(), from = [m.left - s.left, m.top - s.top - 40], pts = [];
    ['own', 'under', 'buffs', 'cds'].forEach(function (id) { var r = $(id).getBoundingClientRect(); pts.push([r.left - s.left + r.width / 2, r.top - s.top + r.height / 2]); });
    $('gaze').firstElementChild.setAttribute('d', pts.map(function (p) { return 'M' + from.map(Math.round).join(' ') + 'L' + p.map(Math.round).join(' '); }).join(''));
  }

  function settled(f) { var run = []; ['own', 'under', 'buffs', 'cds'].forEach(function (id) { if ($(id).getAnimations) run = run.concat($(id).getAnimations()); }); Promise.all(run.map(function (a) { return a.finished.catch(function () {}); })).then(function () { if (off() && ch < 2) f(); }); }

  /* ---- the switch, the chapters, the rows ---- */
  function turned() {
    film.setAttribute('data-ui', by); if (off()) stage.setAttribute('data-off', by); else stage.removeAttribute('data-off'); $('far').textContent = $('far-too').textContent = FAR[by];
    look(); clues(); shelf(); group(); box.textContent = '';
    if (off() && ch < 2) settled(gaze);
  }
  function enter(n) {
    if (n === ch) return;
    if (ch === 4) dress(you);
    ch = n; film.setAttribute('data-ch', n); if (held) hold(held);
    if (n === 3) fill(); else if (life < LIFE * .5) health(621);
    if (n === 4) { has = [true]; dress(4, true); }
    turned(); wind();
  }
  row('you', you, dress); row('foe', foe, walk);
  for (var i = 0; i < 60; i++) $('ticks').appendChild(el('i'));
  $('level').oninput = look; $('ui').addEventListener('change', function (e) { by = e.target.value; turned(); });
  // Physical lands a swing, then an ability
  order.concat('heal').forEach(function (s) {
    var b = el('button', '', s === 'heal' ? 'Heal' : s.charAt(0).toUpperCase() + s.slice(1)); b.type = 'button'; b.setAttribute('data-s', s); b.style.setProperty('--n', SCHOOL[s][0]);
    b.onclick = function () { turn++; if (s === 'heal') heal(96); else hurt(60 + turn * 13 % 40, s); if (s === 'physical') setTimeout(function () { hurt(140 + turn * 13 % 40, 'ability'); }, 600); }; $('schools').appendChild(b);
  });
  stage.addEventListener('keydown', function (e) {      // the action bar's own keys, while you are on the screen
    var k = +e.key; if (k >= 1 && k <= 9 && !e.ctrlKey && !e.metaKey && !e.altKey) { var r = d.querySelectorAll(ch === 1 ? '#foe input' : '#you input')[k - 1]; if (r.offsetParent) { r.checked = true; r.onchange(); r.focus(); } }
  });
  by = (d.querySelector('#ui input:checked') || { value: 'bhud' }).value; fill(); health(621); has = [true]; dress(you); walk(foe); turned();
  if ('IntersectionObserver' in window) {
    var mid = new IntersectionObserver(function (all) { all.forEach(function (x) { if (x.isIntersecting) enter(+x.target.getAttribute('data-n') || 0); }); }, { rootMargin: '-50% 0px -50% 0px' });
    Array.prototype.forEach.call(d.querySelectorAll('.open, .ch'), function (s) { mid.observe(s); });
    new IntersectionObserver(function (all) { seen = all[all.length - 1].isIntersecting; wind(); }).observe(film);
  }
  d.addEventListener('visibilitychange', wind); still.addEventListener('change', wind); addEventListener('resize', function () { if (off() && ch < 2) gaze(); });
  wind();

  /* ---- ask it: the add-on's own answers, as its tests heard them ---- */
  var SAID = @@SAID@@;
  function answer(cmd) {
    var c = $('chat'); c.textContent = ''; c.appendChild(el('p', 'typed', cmd));
    SAID[cmd].forEach(function (l, i) { var p = el('p', i && !/^\w+HUD/.test(l) ? 'in' : ''); if (!i) { p.appendChild(el('b', '', 'BonhommeHUD')); p.appendChild(d.createTextNode(': ')); } p.appendChild(d.createTextNode(l)); c.appendChild(p); });
    Array.prototype.forEach.call($('cmds').children, function (b) { b.setAttribute('aria-pressed', String(b.textContent === cmd)); });
  }
  Object.keys(SAID).forEach(function (cmd, i) { var b = el('button', '', cmd); b.type = 'button'; b.setAttribute('aria-pressed', String(!i)); b.onclick = function () { answer(cmd); }; $('cmds').appendChild(b); });

  /* ---- the slides: two arrows for a mouse without a sideways wheel ---- */
  var strip = $('strip'), step = function (way) { strip.scrollBy({ left: way * Math.max(300, strip.clientWidth * .6), behavior: still.matches ? 'auto' : 'smooth' }); };
  function ends() { $('prev').disabled = strip.scrollLeft < 8; $('next').disabled = strip.scrollLeft > strip.scrollWidth - strip.clientWidth - 8; }
  $('prev').onclick = function () { step(-1); }; $('next').onclick = function () { step(1); }; strip.addEventListener('scroll', ends, { passive: true }); addEventListener('resize', ends); ends();
})();
