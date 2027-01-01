// Every tool in Pyro: name, what it does, extra search words, icon.
const tools = [
  ["Focus timer", "Work in timed sessions with breaks, a history and a streak.", "pomodoro concentrate study break", '<circle cx="12" cy="13" r="8"/><path d="M12 9v4l3 2M9 2h6"/>'],
  ["Junk cleaner", "Finds caches, old logs and leftovers, and moves what you choose to the Trash.", "clean space cache delete", '<path d="M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13M10 11v5M14 11v5"/>'],
  ["Window snapping", "Puts the front window in a half, third or corner of the screen with a shortcut.", "windows move resize tile left right split", '<rect x="3" y="4" width="18" height="16" rx="2"/><path d="M12 4v16"/>'],
  ["Clipboard history", "Remembers the last 100 pieces of text you copied. Off until you turn it on.", "copy paste", '<rect x="6" y="4" width="12" height="17" rx="2"/><path d="M9 4V2h6v2M9 10h6M9 14h6"/>'],
  ["Copy text from the screen", "Drag over any picture or video and paste the words.", "ocr screenshot read image", '<path d="M4 8V4h4M16 4h4v4M20 16v4h-4M8 20H4v-4M8 9h8M12 9v7"/>'],
  ["Storage map", "Shows what is filling your disk, folder by folder.", "disk space size full", '<path d="M3 4h18v16H3zM13 4v16M13 12h8"/>'],
  ["Automations", "Runs several steps in a row, on a schedule, by shortcut or when a session ends.", "routine schedule workflow", '<path d="M13 2 5 14h6l-1 8 8-12h-6z"/>'],
  ["System monitor", "Live processor, memory, network and battery figures, and which apps use the most.", "cpu ram slow activity", '<path d="M2 12h5l3-8 4 16 3-8h5"/>'],
  ["Keyboard cleaning", "Blocks key presses while you wipe the keys, then gives them back.", "lock wipe crumbs", '<rect x="2" y="6" width="20" height="12" rx="2"/><path d="M6 10h.01M10 10h.01M14 10h.01M18 10h.01M8 14h8"/>'],
  ["Duplicates", "Finds files with exactly the same contents, whatever they are called.", "copies same files", '<rect x="8" y="8" width="12" height="12" rx="2"/><path d="M16 8V4H4v12h4"/>'],
  ["Colour picker", "Click anything on screen to copy its colour code.", "color hex eyedropper design", '<path d="m13 7 4 4L8 20H4v-4zM12 6l6 6M15 4.5a2.8 2.8 0 0 1 4.5 4.5L17 11l-4-4z"/>'],
  ["Rename files", "Changes many file names at once. You see every new name first, and you can undo it.", "batch bulk names", '<path d="M8 4h3v16H8M14 4h-3M14 20h-3M4 9h3M15 9h5v6h-5M7 15H4V9"/>'],
  ["Shrink images", "Makes smaller or converted copies, without the hidden location details.", "photos compress resize convert jpeg heic png", '<rect x="3" y="4" width="18" height="16" rx="2"/><circle cx="8.5" cy="9.5" r="1.5"/><path d="m4 18 5-5 3 3 4-5 5 6"/>'],
  ["Keep awake", "Stops your Mac from sleeping for as long as you say.", "caffeine sleep", '<path d="M4 9h13v6a5 5 0 0 1-5 5H9a5 5 0 0 1-5-5zM17 10h2a2 2 0 0 1 0 5h-2M8 2v3M12 2v3"/>'],
  ["Snippets", "Pastes text you type often, like an address or a reply.", "template text expand", '<path d="M5 6h14M5 11h14M5 16h8M17 15v6M14 18h6"/>'],
  ["Uninstaller", "Removes an app along with the files it left behind.", "delete app remove", '<rect x="4" y="4" width="16" height="16" rx="4"/><path d="m9 9 6 6M15 9l-6 6"/>'],
  ["Text tools", "Formats JSON, encodes, hashes and tidies text on your Mac.", "json base64 hash developer uuid", '<path d="M9 4C5 4 8 11 4 12c4 1 1 8 5 8M15 4c4 0 1 7 5 8-4 1-1 8-5 8"/>'],
  ["Open ports", "Lists which of your programs are waiting for network connections.", "network developer localhost", '<circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3c5 5 5 13 0 18M12 3c-5 5-5 13 0 18"/>'],
].map(([name, about, words, icon]) => ({ name, about, words, icon: `<svg viewBox="0 0 24 24" aria-hidden="true">${icon}</svg>` }));

const $ = id => document.getElementById(id);
const moving = document.documentElement.classList.contains("moving");

// The hoard
{
  const hoard = document.querySelector(".hoard"), caption = $("caption");
  const resting = "Every coin is a tool. Pick one.";
  const rows = [[7, 0], [6, -.72], [5, -1.44]];
  let n = 0;
  const coins = [];
  rows.forEach(([count, y], row) => {
    for (let i = 0; i < count; i++, n++) {
      const t = tools[n], c = document.createElement("span");
      const wobble = Math.sin(n * 12.9898) * .5;
      const rest = { x: (i - (count - 1) / 2) * .9, y: y + wobble * .14, r: wobble * 34 };
      c.className = "coin"; c.innerHTML = t.icon;
      c.style.zIndex = 10 - row * 3 + (i % 2);
      c.style.setProperty("--x", rest.x); c.style.setProperty("--y", rest.y); c.style.setProperty("--r", `${rest.r}deg`);
      coins.push({ el: c, n, row, rest });
      const show = () => { hoard.querySelector(".on")?.classList.remove("on"); c.classList.add("on"); caption.textContent = t.name; };
      c.addEventListener("pointerenter", show); c.addEventListener("click", show);
      $("coins").append(c);
    }
  });
  hoard.addEventListener("pointerleave", () => { hoard.querySelector(".on")?.classList.remove("on"); caption.textContent = resting; });
  const settle = () => { hoard.classList.add("settled"); caption.textContent = resting; };

  // The opening. Everything is worked out up front and handed to the browser's own animation engine,
  // so it keeps its pace even while the page is busy.
  const play = () => {
    const fly = hoard.querySelector(".fly"), sit = hoard.querySelector(".sit");
    const W = innerWidth, H = Math.min(innerHeight, document.querySelector(".hero").offsetHeight);
    const box = hoard.getBoundingClientRect(), size = coins[0].el.offsetWidth;
    const homeX = box.left + box.width / 2, homeY = box.bottom + scrollY - size * 1.25;
    const mix = (a, b, t) => a + (b - a) * t, clamp = (v, a, b) => Math.min(b, Math.max(a, v));
    const steps = (count, frame) => Array.from({ length: count + 1 }, (_, i) => frame(i / count));
    const running = [];
    const run = (el, frames, options) => { const a = el.animate(frames, { fill: "both", ...options }); running.push(a); return a; };

    // The dragon swoops in on a curve, banking with it, and slows to a hover over the pile.
    const enter = 450, flight = 2100;
    const P = [[-homeX - size * 4, -H * .42], [-W * .5, H * .3], [-W * .22, -H * .5], [0, -size * .55]];
    const curve = (t, k) => { const u = 1 - t; return u * u * u * P[0][k] + 3 * u * u * t * P[1][k] + 3 * u * t * t * P[2][k] + t * t * t * P[3][k]; };
    const pace = t => 1 - (1 - t) ** 2.2;
    const path = steps(60, t => {
      const e = pace(t), d = .01, dx = curve(Math.min(e + d, 1), 0) - curve(e - d, 0), dy = curve(Math.min(e + d, 1), 1) - curve(e - d, 1);
      const bank = clamp(Math.atan2(dy, Math.abs(dx) + 1) * 57.3 * .45, -20, 20) * (1 - e ** 6);
      return { x: curve(e, 0), t, transform: `translate(${curve(e, 0)}px, ${curve(e, 1)}px) rotate(${bank}deg) scale(${mix(.72, 1, e)})` };
    });

    // Each coin lifts off as the dragon passes, arcs over in its wake, turns once and drops into place.
    let landed = 0;
    for (const { el, n, row, rest } of coins) {
      const from = [W * (.05 + .9 * (n + .5) / 18) - homeX, H * (.13 + .74 * ((n * 5) % 18) / 17) - homeY];
      const to = [rest.x * size, rest.y * size];
      const over = [mix(from[0], to[0], .62), Math.min(from[1], to[1]) - H * .2];
      const tilt = Math.cos(n * 78.233) * 70;
      const pass = path.find(p => p.x >= from[0])?.t ?? 1;
      const start = enter + flight * Math.min(pass, .5) + 60 + row * 130 + n * 14, length = 1250;
      run(el, [{ opacity: 0, scale: .4 }, { opacity: 1, scale: 1 }], { duration: 700, delay: n * 24, easing: "cubic-bezier(.22, 1, .36, 1)" });
      run(el, steps(40, t => {
        const e = .55 * t * t * (3 - 2 * t) + .45 * t ** 2.1, u = 1 - e;
        const at = k => u * u * from[k] + 2 * u * e * over[k] + e * e * to[k];
        return { transform: `translate(${at(0)}px, ${at(1)}px) rotate(${mix(tilt, rest.r, e)}deg) rotateY(${360 * e}deg)` };
      }), { duration: length, delay: start });
      run(el, [{ translate: "0 0", easing: "ease-out" }, { translate: "0 -.55rem", easing: "ease-in", offset: .36 }, { translate: "0 0", easing: "ease-out", offset: .7 }, { translate: "0 -.12rem", easing: "ease-in", offset: .85 }, { translate: "0 0" }], { duration: 420, delay: start + length, fill: "none" });
      landed = Math.max(landed, start + length);
    }

    // Touchdown: it drops the last stretch, the pile gives a little, and a few embers come up.
    const touch = Math.max(enter + flight + 120, landed + 60) + 230;
    run(fly, path.map(({ transform }) => ({ transform })), { duration: flight, delay: enter });
    run(fly, [{ translate: "0 0" }, { translate: `0 ${size * .6}px` }], { duration: 260, delay: touch - 230, easing: "cubic-bezier(.5, 0, .9, .6)" });
    run(fly, [{ opacity: 1 }, { opacity: 0 }], { duration: 130, delay: touch - 60 });
    run(sit, [{ opacity: 0 }, { opacity: 1 }], { duration: 90, delay: touch - 60 });
    run(sit, [{ transform: "scale(1.07, .86)", easing: "cubic-bezier(.2, .7, .3, 1)" }, { transform: "scale(.975, 1.035)", offset: .38, easing: "ease-in-out" }, { transform: "scale(1.008, .99)", offset: .7, easing: "ease-in-out" }, { transform: "none" }], { duration: 800, delay: touch - 60 });
    for (const { el, row, rest } of coins)
      run(el, [{ translate: "0 0", easing: "ease-out" }, { translate: `${rest.x * .05}rem ${.1 + row * .11}rem`, offset: .25, easing: "ease-in-out" }, { translate: "0 0" }], { duration: 560, delay: touch + Math.abs(rest.x) * 22, fill: "none" });
    const embers = Array.from({ length: 16 }, (_, i) => {
      const e = document.createElement("span"), side = (i / 15 - .5) * 2;
      e.className = "ember"; hoard.append(e);
      const x = side * size * (1.6 + (i * 7 % 5) * .22), up = size * (.9 + (i * 5 % 7) * .28);
      const timing = { duration: 950 + (i * 11 % 6) * 110, delay: touch + (i * 3 % 5) * 18 };
      run(e, [{ transform: `translate(${x * .55}px, 0) scale(1)` }, { transform: `translate(${x}px, ${-up}px) scale(.35)` }], { ...timing, easing: "cubic-bezier(.15, .7, .4, 1)" });
      run(e, [{ opacity: 0 }, { opacity: 1, offset: .06 }, { opacity: 1, offset: .45 }, { opacity: 0 }], timing);
      return e;
    });
    run(caption, [{ opacity: 0 }, { opacity: 1 }], { duration: 700, delay: touch + 350 });
    caption.textContent = resting;

    Promise.allSettled(running.map(a => a.finished)).then(() => {
      settle();
      running.forEach(a => a.cancel());
      embers.forEach(e => e.remove());
    });
  };

  if (!moving || !hoard.animate) settle();
  else {
    // Start once the art is ready (but never wait long for it) and the page is really on screen.
    const ready = Promise.race([Promise.allSettled([...hoard.querySelectorAll("img")].map(i => i.decode())), new Promise(r => setTimeout(r, 1500))]);
    const seen = () => new Promise(r => requestAnimationFrame(() => requestAnimationFrame(r)));
    ready.then(seen).then(play);
  }
}

// The command bar
{
  const ask = $("ask"), list = $("answers"), about = $("about");
  let found = [], at = 0;

  // Plain arithmetic with brackets. Returns null for anything else.
  const sum = text => {
    if (!/^[\d\s.+\-*/()]+$/.test(text) || !/\d\s*[+\-*/]/.test(text)) return null;
    const s = text.replace(/\s/g, ""); let i = 0;
    const atom = () => {
      if (s[i] === "-") { i++; return -atom(); }
      if (s[i] === "(") { i++; const v = add(); if (s[i++] !== ")") throw 0; return v; }
      const m = /^(\d+\.?\d*|\.\d+)/.exec(s.slice(i)); if (!m) throw 0;
      i += m[0].length; return +m[0];
    };
    const mul = () => { let v = atom(); while ("*/".includes(s[i]) && s[i]) v = s[i++] === "*" ? v * atom() : v / atom(); return v; };
    const add = () => { let v = mul(); while ("+-".includes(s[i]) && s[i]) v = s[i++] === "+" ? v + mul() : v - mul(); return v; };
    try { const v = add(); return i === s.length && Number.isFinite(v) ? +v.toFixed(8) : null; } catch { return null; }
  };

  const search = text => {
    const q = text.trim().toLowerCase();
    if (!q) return tools;
    const v = sum(q);
    if (v !== null) return [{ name: String(v), about: "In the app, pressing Return copies the answer.", icon: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M5 9h14M5 15h14"/></svg>' }];
    const gs = /^gs\s+(.+)/.exec(text.trim());
    if (gs) return [{ name: `Search Google Scholar for “${gs[1]}”`, about: "Press Return or click to open the search. In the app you can add your own sites and keywords.", url: "https://scholar.google.com/scholar?q=" + encodeURIComponent(gs[1]), icon: '<svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="11" cy="11" r="7"/><path d="m16 16 5 5"/></svg>' }];
    const rank = t => t.name.toLowerCase().startsWith(q) ? 0 : t.name.toLowerCase().includes(q) ? 1 : t.words.includes(q) ? 2 : t.about.toLowerCase().includes(q) ? 3 : 9;
    return tools.filter(t => rank(t) < 9).sort((a, b) => rank(a) - rank(b));
  };

  const choose = (i, scroll) => {
    at = i;
    [...list.children].forEach((li, n) => li.role === "option" && li.setAttribute("aria-selected", n === i));
    about.textContent = found[i]?.about ?? "";
    found.length ? ask.setAttribute("aria-activedescendant", "answer-" + i) : ask.removeAttribute("aria-activedescendant");
    const li = list.children[i];
    list.style.setProperty("--y", `${li.offsetTop}px`);
    list.style.setProperty("--h", found.length ? `${li.offsetHeight}px` : "0px");
    if (scroll) list.scrollTop = Math.min(li.offsetTop - 8, Math.max(list.scrollTop, li.offsetTop + li.offsetHeight - list.clientHeight + 8));
  };
  const open = () => { const u = found[at]?.url; if (u) window.open(u, "_blank", "noopener"); };
  const draw = () => {
    found = search(ask.value);
    list.replaceChildren(...found.map((t, i) => {
      const li = document.createElement("li");
      li.id = "answer-" + i; li.role = "option"; li.innerHTML = t.icon;
      li.append(t.name);
      li.addEventListener("pointermove", () => at !== i && choose(i));
      li.addEventListener("click", () => { choose(i); open(); });
      return li;
    }));
    if (!found.length) {
      const li = document.createElement("li"); li.className = "none"; li.role = "presentation";
      li.textContent = "The dragon came back empty. Try “clean” or “colour”.";
      list.append(li);
    }
    list.scrollTop = 0;
    list.classList.add("fresh");
    choose(0);
    list.offsetHeight; // apply the jump before gliding is allowed again
    list.classList.remove("fresh");
  };
  ask.addEventListener("input", draw);
  ask.addEventListener("keydown", e => {
    if (e.key === "ArrowDown" || e.key === "ArrowUp") { e.preventDefault(); if (found.length) choose((at + (e.key === "ArrowDown" ? 1 : found.length - 1)) % found.length, true); }
    else if (e.key === "Enter") open();
    else if (e.key === "Escape") { ask.value = ""; draw(); }
  });
  draw();
  addEventListener("resize", () => choose(at));
  document.fonts?.ready.then(() => choose(at));
}

// The dragons. Eggs hatch when you pick them, and the page puts on that dragon's colours.
{
  const looks = [
    ["ember", "Ember", "Yours from the start", "Hello! Hello! Hello!", "First out of the shell and first to every job. Hops when excited, which is always."],
    ["moss", "Moss", "3 sessions", "Oh. Hello there.", "Naps in sunny spots, grows a leaf for every kindness, and has never once hurried."],
    ["frost", "Frost", "10 sessions", "You are right on schedule.", "Keeps a tidy cave and a tidier schedule. Shivers with joy at an empty inbox."],
    ["amethyst", "Amethyst", "25 sessions", "I dreamt about you.", "Floats a little when nobody is looking. Collects crystals and half-finished ideas."],
    ["gold", "Gold", "50 sessions", "You may applaud.", "Wears the crown to breakfast. Believes every finished task deserves a fanfare."],
    ["shadow", "Shadow", "100 sessions", "You found me.", "Arrives without a sound and stays up late with you. The rarest company there is."]];
  $("looks").innerHTML = looks.map(([id, name, need]) => `<label${id === "ember" ? ' class="hatched"' : ""}><input type="radio" name="look" value="${id}"${id === "ember" ? " checked" : ""}>
    <span class="spot">${id === "ember" ? "" : `<img class="egg" src="img/egg-${id}.webp" alt="" width="260" height="320" loading="lazy">`}<img class="whelp" ${id === "ember" ? "" : "data-"}src="img/idle-${id}.webp" alt="" width="640" height="530"></span><b>${name}</b><span class="need">${need}</span></label>`).join("");
  const root = document.documentElement, says = $("says");
  const speak = id => { const [, , , line, story] = looks.find(l => l[0] === id), q = document.createElement("q"); q.textContent = line; says.replaceChildren(q, " ", story); };
  speak("ember");
  const posed = [...document.querySelectorAll("img[data-pose]")];
  const source = (img, look) => `img/${img.dataset.pose}-${look}.webp`;
  const wear = (look, label) => {
    root.dataset.look = look;
    posed.forEach(i => { i.src = source(i, look); });
    label.classList.add("hatched"); label.classList.remove("cracking");
    speak(look);
    document.querySelector("meta[name=theme-color]").content = getComputedStyle(root).getPropertyValue("--ground").trim();
  };
  const fetched = src => { const i = new Image(); i.src = src; return i.decode().catch(() => {}); };
  const pause = ms => new Promise(r => setTimeout(r, ms));
  let latest, wanted;
  $("looks").addEventListener("change", async e => {
    const look = wanted = e.target.value, label = e.target.parentElement, whelp = label.querySelector(".whelp"), isNew = !label.classList.contains("hatched");
    whelp.src ||= whelp.dataset.src;
    if (isNew && moving) label.classList.add("cracking");
    // Have the new dragon's pictures ready first, but never keep anyone waiting for long.
    await Promise.all([Promise.race([Promise.all([...posed.map(i => source(i, look)), `img/scene-${look}.webp`, whelp.src].map(fetched)), pause(2500)]), moving && isNew && pause(560)]);
    if (wanted !== look) return label.classList.remove("cracking");
    const pop = () => isNew && moving && whelp.animate([{ transform: "scale(.3)" }, { transform: "scale(1.16)", offset: .45 }, { transform: "scale(.95)", offset: .72 }, { transform: "none" }], { duration: 620, easing: "ease-out" });
    if (!moving || !document.startViewTransition) { wear(look, label); pop(); return; }
    const b = label.querySelector(".spot").getBoundingClientRect();
    const x = b.left + b.width / 2, y = b.top + b.height / 2;
    const reach = Math.hypot(Math.max(x, innerWidth - x), Math.max(y, innerHeight - y));
    root.classList.add("recolouring");
    const change = latest = document.startViewTransition(() => wear(look, label));
    change.ready.then(() => { pop(); root.animate({ clipPath: [`circle(0 at ${x}px ${y}px)`, `circle(${reach}px at ${x}px ${y}px)`] },
      { duration: 950, easing: "cubic-bezier(.45, 0, .15, 1)", fill: "both", pseudoElement: "::view-transition-new(root)" }); }).catch(() => {});
    change.finished.finally(() => latest === change && root.classList.remove("recolouring"));
  });
}

// Fireworks, drawn only while they are in the air.
{
  const fuse = $("fuse"), flames = ["#ffb23e", "#c8ee6b", "#a9dcff", "#f0b4ff", "#ffd84a", "#b9f3e1"];
  let busy = false;
  fuse.addEventListener("click", () => {
    if (busy) return;
    if (!moving) { fuse.textContent = "Happy birthday, whenever it is"; return; }
    busy = true;
    const sky = document.createElement("canvas"), d = Math.min(devicePixelRatio, 2), W = innerWidth, H = innerHeight;
    sky.id = "sky"; sky.width = W * d; sky.height = H * d; sky.setAttribute("aria-hidden", "true"); document.body.append(sky);
    const ctx = sky.getContext("2d"); ctx.scale(d, d);
    const rise = .85, fall = 1.9, count = W < 700 ? 90 : 170;
    const rockets = Array.from({ length: 11 }, (_, n) => ({ at: n * .42, x: W * (.12 + .76 * Math.random()), y: H * (.14 + .32 * Math.random()), lean: (Math.random() - .5) * 90, colour: flames[n % 6],
      sparks: Array.from({ length: count }, () => { const a = Math.random() * 6.283, v = (.35 + .65 * Math.sqrt(Math.random())) * Math.min(W, H) * .34; return [Math.cos(a) * v, Math.sin(a) * v, .6 + Math.random() * .4]; }) }));
    const start = performance.now();
    const draw = now => {
      const t = (now - start) / 1000; let alive = false;
      ctx.clearRect(0, 0, W, H); ctx.globalCompositeOperation = "lighter";
      for (const r of rockets) {
        const a = t - r.at; if (a < rise + fall) alive = true;
        if (a < 0 || a > rise + fall) continue;
        ctx.fillStyle = r.colour;
        if (a < rise) { const e = 1 - (1 - a / rise) ** 2.4; ctx.globalAlpha = .9; ctx.fillRect(r.x + r.lean * (1 - e), H + (r.y - H) * e, 2.5, 14); continue; }
        const b = a - rise, drag = 1 - Math.exp(-3 * b);
        for (const [vx, vy, life] of r.sparks) {
          const left = 1 - b / (fall * life); if (left <= 0) continue;
          ctx.globalAlpha = Math.min(1, left * 1.6); const s = 1.2 + left * 2.2;
          ctx.fillRect(r.x + vx * drag, r.y + vy * drag + 46 * b * b, s, s);
        }
      }
      if (alive) requestAnimationFrame(draw); else { sky.remove(); busy = false; }
    };
    requestAnimationFrame(draw);
  });
}

// The newest release, straight from GitHub, so the page never promises a version that is not there.
fetch("https://api.github.com/repos/mariamkhalid01/pyro/releases/latest").then(r => {
  if (r.status === 404) $("release").textContent = "The first version isn’t out yet. It will appear here as soon as it is.";
  return r.ok ? r.json() : null;
}).then(release => {
  const dmg = release?.assets.find(a => a.name.endsWith(".dmg"));
  if (!dmg) return;
  const version = release.tag_name.replace(/^v/, "");
  const when = new Date(release.published_at).toLocaleDateString(undefined, { day: "numeric", month: "long", year: "numeric" });
  // One press downloads the disk image, then the page shows what to do with it.
  for (const button of document.querySelectorAll("[data-install]")) {
    button.href = dmg.browser_download_url;
    button.addEventListener("click", () => {
      $("after").open = true;
      $("after").scrollIntoView({ behavior: moving ? "smooth" : "auto", block: "center" });
    });
  }
  const notes = document.createElement("a"); notes.href = release.html_url; notes.textContent = "What changed";
  $("release").replaceChildren(`${(dmg.size / 1e6).toFixed(1)} MB, version ${version}, released ${when}. `, notes);
  document.querySelector("[data-version]").textContent = `. Version ${version}`;
}).catch(() => {});

// The dragon only breathes fire once you can see it.
if (moving && "IntersectionObserver" in window) {
  const fire = $("fire");
  fire.classList.add("held");
  new IntersectionObserver(([e], seen) => {
    if (!e.isIntersecting) return;
    seen.disconnect();
    fire.classList.add("lit");
    fire.offsetWidth;
    fire.classList.remove("held");
  }, { threshold: .6 }).observe(fire);
}
