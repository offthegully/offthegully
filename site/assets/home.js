// Home page hero: the diver backflips off the left cliff, and each splash
// brings one of the site's leaps (software, writing, ...) up out of the water.
// The leaps come from the links under the scene (src/index.njk).
(() => {
  const svg = document.querySelector(".hero-scene");
  if (!svg) return;

  const NS = "http://www.w3.org/2000/svg";
  const $ = (id) => document.getElementById(id);
  const diver = $("hero-diver");
  const arms = $("hero-arms");
  const splash = $("hero-splash");
  const ripples = $("hero-ripples");
  const word = $("hero-word");
  const wordLink = $("hero-word-link");
  const links = [...document.querySelectorAll(".hero-leaps a")];
  const leaps = links.map((a) => ({ word: a.textContent, url: a.getAttribute("href") }));

  // Scene geometry, in viewBox units. Feet rest on the cliff ledge at y=100.
  const START = { x: 96, y: 76 };
  const ENTRY = { x: 215, y: 246 };   // where the diver meets the water
  const ARC = 75;                     // how far the flight bows above a straight line
  const SPIN = -540;                  // one and a half backflips, head first in

  // Timeline of one dive, in ms.
  const STAND = 700;                  // on the edge, arms swinging up
  const FLIGHT = 1300;                // edge to water (t = 0..1)
  const WORD_IN = 700, WORD_HOLD = 1500, WORD_OUT = 500;
  const CYCLE = STAND + FLIGHT + 250 + WORD_IN + WORD_HOLD + WORD_OUT;

  const lerp = (a, b, t) => a + (b - a) * t;
  const clamp01 = (t) => Math.min(1, Math.max(0, t));
  const easeOut = (t) => 1 - (1 - t) ** 3;
  const easeInOut = (t) => (t < 0.5 ? 4 * t ** 3 : 1 - (-2 * t + 2) ** 3 / 2);

  function placeDiver(t) {
    // Linear in x, parabolic in y: a thrown body.
    const x = lerp(START.x, ENTRY.x, t);
    const y = lerp(START.y, ENTRY.y, t) - ARC * 4 * t * (1 - t);
    diver.setAttribute("transform", `translate(${x} ${y}) rotate(${SPIN * easeInOut(clamp01(t))}) scale(1.25)`);
  }

  function setArms(up) {
    // Shoulder at (2,-9). Down and back at rest, overhead for the dive.
    const a = lerp(110, -62, up) * Math.PI / 180;
    arms.setAttribute("d", `M2 -9 L${(2 + 14 * Math.cos(a)).toFixed(1)} ${(-9 + 14 * Math.sin(a)).toFixed(1)}`);
  }

  function setLeap(i) {
    word.textContent = leaps[i].word;
    wordLink.setAttribute("href", leaps[i].url);
    links.forEach((a, j) => a.classList.toggle("is-active", j === i));
  }

  // Splash: droplets thrown up and out under gravity, plus rings on the water.
  let drops = [];
  function makeSplash() {
    splash.replaceChildren();
    ripples.replaceChildren();
    drops = Array.from({ length: 16 }, () => {
      const el = document.createElementNS(NS, "circle");
      el.setAttribute("r", (1.4 + Math.random() * 2.2).toFixed(1));
      splash.append(el);
      return { el, vx: (Math.random() - 0.5) * 70, vy: -(70 + Math.random() * 90) };
    });
    for (let i = 0; i < 3; i++) {
      const el = document.createElementNS(NS, "ellipse");
      el.setAttribute("cx", ENTRY.x);
      el.setAttribute("cy", ENTRY.y + 2);
      ripples.append(el);
    }
  }

  function drawSplash(ms) {
    const s = ms / 1000;
    for (const d of drops) {
      const y = ENTRY.y + d.vy * s + 0.5 * 420 * s * s;
      d.el.setAttribute("cx", ENTRY.x + d.vx * s);
      d.el.setAttribute("cy", Math.min(y, ENTRY.y + 4));
      d.el.setAttribute("opacity", y > ENTRY.y + 3 ? 0 : 1);
    }
    [...ripples.children].forEach((el, i) => {
      const r = clamp01((ms - i * 220) / 1600);
      el.setAttribute("rx", 4 + r * 55);
      el.setAttribute("ry", (4 + r * 55) * 0.16);
      el.setAttribute("opacity", r > 0 ? 1 - r : 0);
    });
  }

  function drawWord(ms) {
    // Rises out of the splash, holds, then fades.
    const rise = easeOut(clamp01(ms / WORD_IN));
    const fade = 1 - clamp01((ms - WORD_IN - WORD_HOLD) / WORD_OUT);
    word.setAttribute("y", lerp(ENTRY.y + 36, 196, rise));
    word.setAttribute("opacity", Math.min(rise * 1.5, 1) * fade);
  }

  // Reduced motion: one still frame, mid-flip, no loop.
  if (matchMedia("(prefers-reduced-motion: reduce)").matches) {
    setArms(1);
    placeDiver(0.38);
    return;
  }

  let leap = -1, splashed = false, t0 = null;

  function frame(now) {
    if (t0 === null) t0 = now;
    const ms = now - t0;
    const at = ms % CYCLE;

    if (at < STAND) {
      if (splashed || leap < 0) {           // a new dive begins
        splashed = false;
        leap = (leap + 1) % leaps.length;
        setLeap(leap);
        word.setAttribute("opacity", 0);
      }
      diver.style.opacity = clamp01(at / 250);
      setArms(easeInOut(clamp01((at - 250) / (STAND - 250))));
      placeDiver(0);
    } else {
      const t = (at - STAND) / FLIGHT;
      placeDiver(Math.min(t, 1.25));      // past 1 it slides under the water line
      const hit = STAND + FLIGHT * 0.93;    // head breaks the surface
      if (at >= hit) {
        if (!splashed) { splashed = true; makeSplash(); }
        drawSplash(at - hit);
        drawWord(at - hit - 150);
      }
    }
    requestAnimationFrame(frame);
  }

  requestAnimationFrame(frame);
})();
