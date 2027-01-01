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

// The hoard
{
  const hoard = document.querySelector(".hoard"), caption = $("caption");
  const resting = "Every coin is a tool. Pick one.";
  const rows = [[7, 0], [6, -.72], [5, -1.44]];
  let n = 0;
  rows.forEach(([count, y], row) => {
    for (let i = 0; i < count; i++, n++) {
      const t = tools[n], c = document.createElement("span");
      const wobble = Math.sin(n * 12.9898) * .5, drift = Math.cos(n * 78.233);
      c.className = "coin"; c.innerHTML = t.icon;
      c.style.zIndex = 10 - row * 3 + (i % 2);
      // A spread that looks random but covers the sky evenly, and is the same on every visit.
      const sky = (n * .618034) % 1;
      for (const [k, v] of Object.entries({
        x: (i - (count - 1) / 2) * .9, y: y + wobble * .14, r: `${wobble * 34}deg`, d: `${.25 + n * .045}s`,
        sx: `${-66 + sky * 88}vw`, sy: `${-74 + ((n * 5) % 18) / 17 * 78}vh`, sr: `${drift * 160}deg`,
      })) c.style.setProperty(`--${k}`, v);
      const show = () => { hoard.querySelector(".on")?.classList.remove("on"); c.classList.add("on"); caption.textContent = t.name; };
      c.addEventListener("pointerenter", show); c.addEventListener("click", show);
      $("coins").append(c);
    }
  });
  hoard.addEventListener("pointerleave", () => { hoard.querySelector(".on")?.classList.remove("on"); caption.textContent = resting; });
  const settle = () => { hoard.classList.remove("flying"); hoard.classList.add("settled"); caption.textContent = resting; };
  if (matchMedia("(prefers-reduced-motion: reduce)").matches) settle();
  else {
    hoard.classList.add("scattered");
    const fly = hoard.querySelector(".fly");
    // Counts only time the page is actually being drawn, so a background tab can't skip the landing.
    const after = (ms, done) => {
      let last;
      const tick = now => { ms -= Math.min(now - (last ?? now), 100); last = now; ms > 0 ? requestAnimationFrame(tick) : done(); };
      requestAnimationFrame(tick);
    };
    let begun = false;
    const start = () => {
      if (begun) return;
      begun = true;
      after(900, () => { hoard.classList.replace("scattered", "flying"); after(2350, settle); });
    };
    fly.decode().then(start, start);
    setTimeout(start, 1500); // Never wait on a slow image.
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
    if (scroll && li) list.scrollTop = Math.min(li.offsetTop - list.offsetTop - 8, Math.max(list.scrollTop, li.offsetTop - list.offsetTop + li.offsetHeight - list.clientHeight + 8));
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
    choose(0);
  };
  ask.addEventListener("input", draw);
  ask.addEventListener("keydown", e => {
    if (e.key === "ArrowDown" || e.key === "ArrowUp") { e.preventDefault(); if (found.length) choose((at + (e.key === "ArrowDown" ? 1 : found.length - 1)) % found.length, true); }
    else if (e.key === "Enter") open();
    else if (e.key === "Escape") { ask.value = ""; draw(); }
  });
  draw();
}

// The dragons
{
  const looks = [["ember", "Ember", "Yours from the start", "none"], ["moss", "Moss", "3 sessions", "hue-rotate(100deg) saturate(.8)"], ["frost", "Frost", "10 sessions", "hue-rotate(-158deg) saturate(.85) brightness(1.1)"],
    ["amethyst", "Amethyst", "25 sessions", "hue-rotate(-83deg) saturate(.85)"], ["gold", "Gold", "50 sessions", "hue-rotate(35deg) saturate(1.15) brightness(1.1)"], ["shadow", "Shadow", "100 sessions", "saturate(.12) brightness(.8)"]];
  $("looks").innerHTML = looks.map(([id, name, need, filter]) => `<label><input type="radio" name="look" value="${id}"${id === "ember" ? " checked" : ""}><img src="img/idle.webp" alt="" width="600" height="496" loading="lazy" style="filter:${filter}"><b>${name}</b><span>${need}</span></label>`).join("");
  $("looks").addEventListener("change", e => {
    document.documentElement.dataset.look = e.target.value;
    document.querySelector("meta[name=theme-color]").content = getComputedStyle(document.documentElement).getPropertyValue("--ground").trim();
  });
}

$("copy").addEventListener("click", async e => {
  const b = e.currentTarget;
  try { await navigator.clipboard.writeText($("commands").textContent); b.textContent = "Copied"; }
  catch { getSelection().selectAllChildren($("commands")); b.textContent = "Selected, now press ⌘C"; }
  setTimeout(() => b.textContent = "Copy commands", 2500);
});
