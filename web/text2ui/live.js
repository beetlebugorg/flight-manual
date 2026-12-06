// SPDX-License-Identifier: MIT
//
// The live box of "Make a widget" (web/text2ui/make.tcl). It only
// draws: the Tcl of the panel puts the ztk code in the attribute
// data-t2u-code of a box, and this file runs the code in the
// WebAssembly build of ztk on a canvas in the box, 150 ms after the
// last change. The module comes from <meta name="t2u-ztk"> (the folder
// of ztk.js and ztk.wasm), else play/ at the top of the site. An error
// of the code shows under the canvas, and the last good widget stays.
// After the code, it runs lamp.tcl in the same window: the widget waits
// in the dark, or the lamplighter lights it (data-t2u-lamp).

const assets = new URL("..", import.meta.url);
const root = new URL("..", assets);
const base = new URL(document.querySelector('meta[name="t2u-ztk"]')?.content || "play/", root);
const W = 260, H = 140;
let lib = null;
// The scene of the lamplighter (lamp.tcl), and prefers-reduced-motion.
let lamp = null;
const lampTcl = () => (lamp ??= fetch(new URL("lamp.tcl", import.meta.url)).then((r) => (r.ok ? r.text() : "")));
const calm = matchMedia("(prefers-reduced-motion: reduce)");
const load = () => (lib ??= import(new URL("ztk.js", base).href).then(async (m) => ({ m, module: await m.compileModule(new URL("ztk.wasm", base)) })));
const boxes = new Map();

async function draw(box) {
  const code = box.dataset.t2uCode || "";
  const st = boxes.get(box) ?? { seq: 0, h: null };
  boxes.set(box, st);
  const seq = ++st.seq;
  box.dataset.live = "loading";
  let m, module;
  try {
    ({ m, module } = await load());
  } catch (e) {
    return fail(box, `The ztk web build did not load: ${e.message}`);
  }
  const canvas = document.createElement("canvas");
  canvas.style.width = W + "px";
  canvas.style.height = H + "px";
  // ztk draws only on a canvas in the page: the new canvas waits out of
  // sight until its first frame.
  canvas.style.cssText += ";position:absolute;visibility:hidden";
  box.append(canvas);
  let h;
  try {
    h = await m.start(canvas, { module, width: W, height: H });
  } catch (e) {
    canvas.remove();
    return fail(box, e.message);
  }
  if (seq !== st.seq) { h.destroy(); canvas.remove(); return; }
  const r = h.eval(`wm geometry . ${W}x${H}\n${code}`, true);
  if (!r.ok) { h.destroy(); canvas.remove(); return fail(box, r.result); }
  // The Tcl of the panel gives the state of the light in data-t2u-lamp:
  // dark, go:N (the scene, one time for each Enter), or lit.
  const mode = (box.dataset.t2uLamp || "lit").split(":")[0];
  const scene = await lampTcl();
  if (scene && seq === st.seq) h.eval(`${scene}\nt2u_lamp::show ${mode} ${calm.matches ? 1 : 0}`);
  h.frame?.(performance.now());
  st.h?.destroy();
  st.h = h;
  st.canvas?.remove();
  st.canvas = canvas;
  canvas.style.position = canvas.style.visibility = "";
  box.querySelector(".t2u-err")?.remove();
  box.dataset.live = "1";
}

function fail(box, msg) {
  let e = box.querySelector(".t2u-err");
  if (!e) {
    e = document.createElement("pre");
    e.className = "t2u-err";
    e.setAttribute("role", "status");
    box.append(e);
  }
  e.textContent = msg;
  box.dataset.live = "error";
}

const timers = new Map();
function soon(box) {
  clearTimeout(timers.get(box));
  timers.set(box, setTimeout(() => draw(box), 150));
}

new MutationObserver((records) => {
  for (const r of records) {
    if (r.type === "attributes") soon(r.target);
    for (const n of r.addedNodes ?? []) {
      if (n.nodeType !== 1) continue;
      if (n.matches("[data-t2u-code]")) soon(n);
      n.querySelectorAll?.("[data-t2u-code]").forEach(soon);
    }
  }
}).observe(document.documentElement, { subtree: true, childList: true, attributes: true, attributeFilter: ["data-t2u-code", "data-t2u-lamp"] });
document.querySelectorAll("[data-t2u-code]").forEach(soon);
