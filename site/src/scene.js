// 3D layer for Faultline: the vault centrepiece and the tier emblems.
// Source file. Build: npx esbuild site/src/scene.js --bundle --minify --format=esm --outfile=site/assets/arcade3d.js
import {
  WebGLRenderer, Scene, PerspectiveCamera, AmbientLight, PointLight, DirectionalLight, Group, Mesh, LineSegments,
  IcosahedronGeometry, OctahedronGeometry, DodecahedronGeometry, TetrahedronGeometry, TorusGeometry, BufferGeometry,
  BufferAttribute, MeshStandardMaterial, MeshBasicMaterial, LineBasicMaterial, AdditiveBlending, SRGBColorSpace
} from "three";

const DARK = { t0: 0x8b9995, t1: 0x3ee6a0, t2: 0xffb547, t3: 0xff5d9e, cy: 0x5ad1ff };
const LIGHT = { t0: 0x7b8582, t1: 0x0d9b63, t2: 0xc47a00, t3: 0xd6336c, cy: 0x0b7fb8 };
const isLight = () => document.documentElement.dataset.theme === "light";
const C = DARK;
const onTheme = f => { const h = () => f(isLight()); addEventListener("bh-theme", h); h(); return () => removeEventListener("bh-theme", h); };
const RM = matchMedia("(prefers-reduced-motion: reduce)").matches;
const sm = (a, b, x) => { x = Math.min(1, Math.max(0, (x - a) / (b - a))); return x * x * (3 - 2 * x); };

export function mountVault(canvas, getP) {
  const r = new WebGLRenderer({ canvas, antialias: true, alpha: true, powerPreference: "high-performance" });
  r.outputColorSpace = SRGBColorSpace;
  r.setPixelRatio(Math.min(devicePixelRatio || 1, 1.75));
  const scene = new Scene(), cam = new PerspectiveCamera(34, 1, 0.1, 60);
  const amb = new AmbientLight(0x90a4b0, 0.55); scene.add(amb);
  const key = new PointLight(C.t2, 170, 40); key.position.set(4.5, 3.5, 5); scene.add(key);
  const rim = new PointLight(C.cy, 130, 40); rim.position.set(-5, -2, 3); scene.add(rim);
  const top = new DirectionalLight(0xffffff, 1.6); top.position.set(0, 6, 2); scene.add(top);
  const g = new Group(); scene.add(g);

  // Shell: every face of an icosphere is its own plate, so the vault can open.
  const src = new IcosahedronGeometry(1.6, 1);
  const base = src.attributes.position.array.slice(), n = base.length / 9;
  const dir = new Float32Array(n * 3), amt = new Float32Array(n);
  for (let f = 0; f < n; f++) {
    let cx = 0, cy = 0, cz = 0;
    for (let v = 0; v < 3; v++) { cx += base[f * 9 + v * 3]; cy += base[f * 9 + v * 3 + 1]; cz += base[f * 9 + v * 3 + 2]; }
    cx /= 3; cy /= 3; cz /= 3;
    for (let v = 0; v < 3; v++) { const i = f * 9 + v * 3; base[i] = cx + (base[i] - cx) * 0.93; base[i + 1] = cy + (base[i + 1] - cy) * 0.93; base[i + 2] = cz + (base[i + 2] - cz) * 0.93; }
    const l = Math.hypot(cx, cy, cz); dir[f * 3] = cx / l; dir[f * 3 + 1] = cy / l; dir[f * 3 + 2] = cz / l;
    amt[f] = 0.55 + ((Math.sin(f * 12.9898) * 43758.5453) % 1 + 1) % 1 * 0.9;
  }
  const shellPos = new BufferAttribute(new Float32Array(base), 3);
  src.setAttribute("position", shellPos); src.computeVertexNormals();
  const shell = new Mesh(src, new MeshStandardMaterial({ color: 0x2b3a43, metalness: 0.55, roughness: 0.36, flatShading: true }));
  g.add(shell);
  const edgeGeo = new BufferGeometry(), edgePos = new BufferAttribute(new Float32Array(n * 18), 3);
  edgeGeo.setAttribute("position", edgePos);
  const edges = new LineSegments(edgeGeo, new LineBasicMaterial({ color: C.t2, transparent: true, opacity: 0.5 }));
  g.add(edges);
  function open(e) {
    const p = shellPos.array, q = edgePos.array;
    for (let f = 0; f < n; f++) {
      const ox = dir[f * 3] * e * amt[f], oy = dir[f * 3 + 1] * e * amt[f], oz = dir[f * 3 + 2] * e * amt[f];
      for (let v = 0; v < 3; v++) { const i = f * 9 + v * 3; p[i] = base[i] + ox; p[i + 1] = base[i + 1] + oy; p[i + 2] = base[i + 2] + oz; }
      for (let v = 0; v < 3; v++) { const a = f * 9 + v * 3, b = f * 9 + ((v + 1) % 3) * 3, o = f * 18 + v * 6; q[o] = p[a]; q[o + 1] = p[a + 1]; q[o + 2] = p[a + 2]; q[o + 3] = p[b]; q[o + 4] = p[b + 1]; q[o + 5] = p[b + 2]; }
    }
    shellPos.needsUpdate = true; edgePos.needsUpdate = true;
  }
  // Core: the bug inside.
  const coreMat = new MeshStandardMaterial({ color: 0x2a0d18, emissive: C.t3, emissiveIntensity: 1.1, metalness: 0.2, roughness: 0.35, flatShading: true });
  const core = new Mesh(new OctahedronGeometry(0.62, 0), coreMat); g.add(core);
  const cage = new LineSegments(new BufferGeometry().setAttribute("position", wire(new IcosahedronGeometry(0.95, 0))), new LineBasicMaterial({ color: C.t3, transparent: true, opacity: 0.45 }));
  g.add(cage);
  const inner = new PointLight(C.t3, 0, 12); g.add(inner);
  // Gyroscope rings in the three tier colours.
  const rings = [C.t1, C.t2, C.t3].map((col, i) => {
    const R = 2.25 + i * 0.27, h = new Group();
    h.add(new Mesh(new TorusGeometry(R, 0.01, 6, 160), new MeshBasicMaterial({ color: col, transparent: true, opacity: 0.55 })));
    for (let k = 0; k < 3; k++) { const arc = new Mesh(new TorusGeometry(R, 0.032, 8, 40, 0.5), new MeshBasicMaterial({ color: col, blending: AdditiveBlending, transparent: true, opacity: 0.95 })); arc.rotation.z = k * 2.094 + i; h.add(arc); }
    h.rotation.set(1.2 + i * 0.5, i * 0.9, 0); scene.add(h); return h;
  });
  let w = 0, h = 0, mx = 0, my = 0, tx = 0, ty = 0, raf = 0, vis = true, lastP = -1, dead = false;
  // Day and night: the same vault, relit. Light mode is porcelain plates with ink edges.
  let edgeBase = 0.42;
  const offTheme = onTheme(L => {
    const P = L ? LIGHT : DARK;
    shell.material.color.setHex(L ? 0xf4f1ea : 0x2b3a43); shell.material.metalness = L ? 0.08 : 0.55; shell.material.roughness = L ? 0.62 : 0.36;
    edges.material.color.setHex(L ? 0x1b2126 : DARK.t2); edgeBase = L ? 0.6 : 0.42;
    amb.color.setHex(L ? 0xffffff : 0x90a4b0); amb.intensity = L ? 1.5 : 0.55;
    key.color.setHex(L ? 0xfff1d6 : DARK.t2); key.intensity = L ? 120 : 170; rim.color.setHex(L ? 0xbfe3ff : DARK.cy); rim.intensity = L ? 70 : 130; top.intensity = L ? 1.9 : 1.6;
    coreMat.emissive.setHex(P.t3); coreMat.color.setHex(L ? 0xd6336c : 0x2a0d18); cage.material.color.setHex(P.t3); inner.color.setHex(L ? 0xff8fb5 : DARK.t3);
    rings.forEach((h, i) => h.children.forEach((m, k) => { m.material.color.setHex(P["t" + (i + 1)]); m.material.blending = L ? 1 : AdditiveBlending; m.material.opacity = k ? 0.95 : L ? 0.8 : 0.55; m.material.needsUpdate = true; }));
    lastP = -1;
  });

  const size = () => { const b = canvas.parentElement.getBoundingClientRect(); if (!b.width || (b.width === w && b.height === h)) return; w = b.width; h = b.height; r.setSize(w, h, false); cam.aspect = w / h; cam.updateProjectionMatrix(); lastP = -1; };
  const ro = new ResizeObserver(size); ro.observe(canvas.parentElement); size();
  const io = new IntersectionObserver(es => { vis = es[0].isIntersecting; }); io.observe(canvas);
  const mm = e => { tx = (e.clientX / innerWidth - 0.5); ty = (e.clientY / innerHeight - 0.5); };
  addEventListener("pointermove", mm, { passive: true });
  const t0 = performance.now();
  function frame() {
    if (dead) return; raf = requestAnimationFrame(frame);
    if (!vis || document.hidden || !w) return;
    const p = getP(); if (RM && p === lastP) return; lastP = p;
    const t = RM ? 0 : (performance.now() - t0) / 1000;
    mx += (tx - mx) * 0.05; my += (ty - my) * 0.05;
    const e = sm(0.08, 0.42, p) - sm(0.74, 0.98, p) * 0.7;
    open(e * 0.85);
    g.rotation.y = t * 0.16 + p * 3.4 + mx * 0.5; g.rotation.x = 0.28 + my * 0.3 + Math.sin(t * 0.35) * 0.04;
    core.rotation.y = -t * 0.9; core.rotation.x = t * 0.5; core.scale.setScalar(1 + Math.sin(t * 2.2) * 0.05 + e * 0.25);
    cage.rotation.y = t * 0.3; cage.rotation.z = t * 0.2;
    coreMat.emissiveIntensity = 0.9 + Math.sin(t * 2.2) * 0.25 + e * 0.8; inner.intensity = 6 + e * 55;
    edges.material.opacity = edgeBase + e * 0.35;
    rings.forEach((x, i) => { x.rotation.z = t * (0.22 + i * 0.07) * (i % 2 ? -1 : 1) + p * 2; x.rotation.x = 1.2 + i * 0.5 + p * (1.2 - i * 0.5) + my * 0.2; x.scale.setScalar(1 + e * 0.05 * (i + 1)); });
    const narrow = cam.aspect < 0.9; cam.position.set(0, 0, (narrow ? 11.5 : cam.aspect > 1.3 ? 9.8 : 8.8) + e * 2.1); cam.lookAt(0, 0, 0);
    r.render(scene, cam);
  }
  frame();
  return () => { dead = true; cancelAnimationFrame(raf); ro.disconnect(); io.disconnect(); offTheme(); removeEventListener("pointermove", mm); r.dispose(); r.forceContextLoss(); };
}

function wire(geo) {
  const g = geo.attributes.position.array, out = new Float32Array(g.length * 2);
  for (let f = 0; f < g.length / 9; f++) for (let v = 0; v < 3; v++) { const a = f * 9 + v * 3, b = f * 9 + ((v + 1) % 3) * 3, o = f * 18 + v * 6; out.set([g[a], g[a + 1], g[a + 2], g[b], g[b + 1], g[b + 2]], o); }
  return new BufferAttribute(out, 3);
}

// Tier emblems: one WebGL context renders every emblem, then each is copied into its own 2D canvas.
export function mountEmblems(canvases) {
  const S = 240, cv = document.createElement("canvas");
  const r = new WebGLRenderer({ canvas: cv, antialias: true, alpha: true });
  r.outputColorSpace = SRGBColorSpace; r.setSize(S, S, false);
  const scene = new Scene(), cam = new PerspectiveCamera(30, 1, 0.1, 30); cam.position.z = 6.4;
  const amb = new AmbientLight(0xa0b0b8, 0.7); scene.add(amb);
  const k = new PointLight(0xffffff, 70, 30); k.position.set(3, 4, 5); scene.add(k);
  const f = new PointLight(C.cy, 30, 30); f.position.set(-4, -2, 3); scene.add(f);
  const mat = (col, em = 0.55) => new MeshStandardMaterial({ color: col, emissive: col, emissiveIntensity: em, metalness: 0.7, roughness: 0.3, flatShading: true });
  const dark = new MeshStandardMaterial({ color: 0x1b262c, metalness: 0.8, roughness: 0.35, flatShading: true });
  const lockedMat = new MeshStandardMaterial({ color: 0x56666d, metalness: 0.5, roughness: 0.6, flatShading: true });
  const build = t => {
    const col = C["t" + t], grp = new Group(), spin = new Group(); grp.add(spin);
    const frame = new Mesh(new TorusGeometry(1.42, 0.07, 6, 6), mat(col, 0.35)); frame.rotation.z = Math.PI / 6; grp.add(frame);
    const frame2 = new Mesh(new TorusGeometry(1.2, 0.02, 6, 6), dark); frame2.rotation.z = Math.PI / 6; grp.add(frame2);
    if (t === 0) spin.add(new Mesh(new TetrahedronGeometry(0.55, 0), mat(col, 0.2)));
    if (t === 1) { spin.add(new Mesh(new OctahedronGeometry(0.78, 0), mat(col))); }
    if (t === 2) { spin.add(new Mesh(new IcosahedronGeometry(0.52, 0), mat(col))); for (let i = 0; i < 2; i++) { const o = new Mesh(new TorusGeometry(0.88, 0.04, 8, 48), mat(col, 0.3)); o.rotation.x = Math.PI / 2 + (i ? 0.9 : -0.9); spin.add(o); } }
    if (t === 3) { spin.add(new Mesh(new DodecahedronGeometry(0.5, 0), mat(col, 0.8))); for (let i = 0; i < 3; i++) { const s = new Mesh(new OctahedronGeometry(0.3, 0), mat(col, 0.4)); s.scale.set(i === 0 ? 3.4 : 0.55, i === 1 ? 3.4 : 0.55, i === 2 ? 3.4 : 0.55); spin.add(s); } }
    grp.userData.spin = spin; grp.visible = false; scene.add(grp); return grp;
  };
  const list = [...canvases].map(c => ({ c, ctx: c.getContext("2d"), t: +c.dataset.tier || 0, locked: c.dataset.locked === "1", energy: 1, seen: false }));
  list.forEach(x => { x.c.width = S; x.c.height = S; });
  const tiers = [0, 1, 2, 3].map(build);
  const offTheme = onTheme(L => {
    const P = L ? LIGHT : DARK; amb.intensity = L ? 1.6 : 0.7;
    dark.color.setHex(L ? 0xd9dcde : 0x1b262c); lockedMat.color.setHex(L ? 0xc3c9cc : 0x56666d);
    tiers.forEach((g, t) => g.traverse(o => { if (o.material && o.material !== dark) { o.material.color.setHex(P["t" + t]); o.material.emissive.setHex(P["t" + t]); o.material.metalness = L ? 0.35 : 0.7; } }));
    list.forEach(x => { x.energy = 1; });
  });
  let raf = 0, dead = false, last = 0, once = false;
  const t0 = performance.now();
  function frame(now) {
    if (dead) return; raf = requestAnimationFrame(frame);
    if (document.hidden || now - last < 33 || (RM && once)) return; last = now; once = true;
    // eslint-disable-next-line no-unused-vars -- kept identical to the shipped bundle (assets/arcade3d.js)
    const t = RM ? 0.6 : (now - t0) / 1000;
    for (const x of list) {
      if (!x.c.isConnected) continue;
      const b = x.c.getBoundingClientRect(); if (b.bottom < 0 || b.top > innerHeight) { x.seen = false; continue; }
      // Emblems spin in when they appear and while hovered, then rest: no constant GPU work.
      if (!x.seen) { x.seen = true; x.energy = 1; }
      const hot = x.c.parentElement.matches(":hover") || (x.c.closest("a,.hero2,.thead,.unlock") || x.c).matches(":hover");
      if (hot) x.energy = 1; else x.energy *= 0.965;
      if (x.energy < 0.02 && x.shown && !RM) continue;
      const grp = tiers[x.t]; tiers.forEach(o => { o.visible = o === grp; });
      x.ph = (x.ph || x.t) + 0.05 * x.energy * (RM ? 0 : 1);
      grp.userData.spin.rotation.set(Math.sin(x.ph * 0.7) * 0.25 + 0.3, x.ph * (x.locked ? 0.4 : 1.6), 0);
      grp.rotation.y = Math.sin(x.ph * 0.8) * 0.28;
      scene.overrideMaterial = x.locked ? lockedMat : null;
      r.render(scene, cam);
      x.ctx.clearRect(0, 0, S, S); x.ctx.drawImage(cv, 0, 0);
      if (!x.shown) { x.shown = true; x.c.parentElement.classList.add("live"); }
    }
  }
  raf = requestAnimationFrame(frame);
  return () => { dead = true; cancelAnimationFrame(raf); offTheme(); r.dispose(); r.forceContextLoss(); };
}
