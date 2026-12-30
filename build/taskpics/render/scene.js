import * as THREE from 'three';
const v3 = a => new THREE.Vector3(...a);
const srgb = c => new THREE.Color().setRGB(c[0], c[1], c[2], THREE.SRGBColorSpace);
const css = (c, a = 1) => `rgba(${c.map(x => Math.round(x * 255)).join(',')},${a})`;
// Roblox GetComponents: x,y,z then rotation row by row
const mat4 = c => new THREE.Matrix4().set(c[3], c[4], c[5], c[0], c[6], c[7], c[8], c[1], c[9], c[10], c[11], c[2], 0, 0, 0, 1);
function poly(verts, faces) { // flat-shaded convex solid, each face wound outward automatically
  const p = [], mid = verts.reduce((s, v) => s.add(v3(v)), new THREE.Vector3()).divideScalar(verts.length);
  for (const f of faces) for (let i = 1; i < f.length - 1; i++) {
    let [a, b, c] = [f[0], f[i], f[i + 1]].map(k => v3(verts[k]));
    const n = b.clone().sub(a).cross(c.clone().sub(a));
    if (n.dot(a.clone().sub(mid)) < 0) [b, c] = [c, b];
    p.push(...a, ...b, ...c);
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(p, 3)); g.computeVertexNormals(); return g;
}
const h = .5, geo = {
  Block: new THREE.BoxGeometry(1, 1, 1),
  Ball: new THREE.SphereGeometry(.5, 40, 24),
  Cylinder: new THREE.CylinderGeometry(.5, .5, 1, 40).rotateZ(Math.PI / 2), // Roblox axis = X
  // Wedge: full-height face at +Z, slope descends towards -Z (front)
  Wedge: poly([[-h,-h,-h],[h,-h,-h],[h,-h,h],[-h,-h,h],[-h,h,h],[h,h,h]], [[0,1,2,3],[3,2,5,4],[0,1,5,4],[0,3,4],[1,2,5]]),
  // CornerWedge: apex above the (+X,-Z) corner
  CornerWedge: poly([[-h,-h,-h],[h,-h,-h],[h,-h,h],[-h,-h,h],[h,h,-h]], [[0,1,2,3],[0,1,4],[1,2,4],[2,3,4],[3,0,4]]),
};
geo.Ellipsoid = geo.Ball;
const MATS = { Metal: [.4, .6], DiamondPlate: [.45, .6], CorrodedMetal: [.8, .4], Foil: [.25, .7], Glass: [.05, .1], SmoothPlastic: [.45, 0], Plastic: [.55, 0], Ice: [.15, 0], Marble: [.25, 0] };
function rnd(seed) { return () => (seed = (seed * 16807) % 2147483647) / 2147483647; }
const texCache = {};
function pattern(m) { // greyscale hint of the material, not Roblox's own texture
  if (m in texCache) return texCache[m];
  const kinds = { WoodPlanks: 'plank', Wood: 'grain', Brick: 'brick', Concrete: 'noise', Asphalt: 'noise', Grass: 'noise', LeafyGrass: 'noise', Slate: 'noise', Fabric: 'noise', Carpet: 'noise', Ground: 'noise', Pavement: 'tile', CeramicTiles: 'tile', Cobblestone: 'brick', DiamondPlate: 'tile' };
  const k = kinds[m]; if (!k) return texCache[m] = null;
  const c = document.createElement('canvas'); c.width = c.height = 256; const x = c.getContext('2d'), r = rnd(7);
  x.fillStyle = '#f2f2f2'; x.fillRect(0, 0, 256, 256);
  const grey = (lo, hi, a) => { const g = Math.round(255 * (lo + (hi - lo) * r())); return `rgba(${g},${g},${g},${a})`; };
  if (k === 'noise') for (let i = 0; i < 9000; i++) { x.fillStyle = grey(.6, 1, .5); x.fillRect(r() * 256, r() * 256, 2, 2); }
  if (k === 'grain' || k === 'plank') for (let i = 0; i < 160; i++) { x.fillStyle = grey(.65, 1, .3); x.fillRect(0, r() * 256, 256, 1.5); }
  x.fillStyle = 'rgba(70,70,70,.7)';
  if (k === 'plank') for (let i = 0; i < 4; i++) { x.fillRect(0, i * 64, 256, 2); x.fillRect((i * 97) % 256, i * 64, 2, 64); }
  if (k === 'tile') for (let i = 0; i < 2; i++) { x.fillRect(0, i * 128, 256, 3); x.fillRect(i * 128, 0, 3, 256); }
  if (k === 'brick') for (let i = 0; i < 8; i++) { x.fillRect(0, i * 32, 256, 3); for (let j = 0; j < 4; j++) x.fillRect(j * 64 + (i % 2) * 32, i * 32, 3, 32); }
  const t = new THREE.CanvasTexture(c); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8;
  return texCache[m] = t;
}
function boxUV(size) { // one texture repeat every 8 studs
  const g = geo.Block.clone(), uv = g.attributes.uv, [x, y, z] = size, d = [[z, y], [z, y], [x, z], [x, z], [x, y], [x, y]];
  for (let i = 0; i < 24; i++) { const [a, b] = d[i >> 2]; uv.setXY(i, uv.getX(i) * a / 8, uv.getY(i) * b / 8); }
  return g;
}
function drawGui(x, kids, X, Y, W, H) {
  for (const k of [...kids].sort((a, b) => a.z - b.z)) {
    const w = k.size[0] * W + k.size[1], q = k.size[2] * H + k.size[3];
    const l = X + k.pos[0] * W + k.pos[1] - k.anchor[0] * w, t = Y + k.pos[2] * H + k.pos[3] - k.anchor[1] * q;
    x.save();
    if (k.rot) { x.translate(l + w / 2, t + q / 2); x.rotate(k.rot * Math.PI / 180); x.translate(-l - w / 2, -t - q / 2); }
    const rad = k.corner ? Math.min(k.corner[0] * Math.min(w, q) + k.corner[1], w / 2, q / 2) : 0;
    if (k.bgT < 1 && w > 0 && q > 0) {
      if (k.grad) {
        const g = k.grad, a = g.turn * Math.PI / 180, L = Math.abs(Math.cos(a)) * w + Math.abs(Math.sin(a)) * q, cx = l + w / 2, cy = t + q / 2;
        const f = x.createLinearGradient(cx - Math.cos(a) * L / 2, cy - Math.sin(a) * L / 2, cx + Math.cos(a) * L / 2, cy + Math.sin(a) * L / 2);
        const mul = (c, i) => c.map((v, j) => v * k.bg[j]);
        for (const p of g.stops) f.addColorStop(p.t, css(mul(p.c), (1 - p.a) * (1 - k.bgT)));
        x.fillStyle = f;
      } else x.fillStyle = css(k.bg, 1 - k.bgT);
      x.beginPath(); x.roundRect(l, t, w, q, rad); x.fill();
    }
    if (k.stroke && !k.text) { const o = k.stroke.w; x.strokeStyle = css(k.stroke.c, 1 - k.stroke.t); x.lineWidth = o; x.beginPath(); x.roundRect(l - o / 2, t - o / 2, w + o, q + o, rad ? rad + o / 2 : 0); x.stroke(); }
    if (k.clip) { x.beginPath(); x.rect(l, t, w, q); x.clip(); }
    if (k.image) { x.strokeStyle = 'rgba(255,0,255,.8)'; x.strokeRect(l, t, w, q); }
    if (k.text) {
      const lay = s => {
        x.font = `${k.weight} ${s}px "Titillium Web","Liberation Sans", Arial, sans-serif`; const out = [];
        for (const para of k.text.split('\n')) {
          if (!k.wrapped && !k.scaled) { out.push(para); continue; }
          let cur = ''; for (const word of para.split(' ')) { const n = cur ? cur + ' ' + word : word; if (cur && x.measureText(n).width > w) { out.push(cur); cur = word; } else cur = n; } out.push(cur);
        } return out;
      };
      let s = k.textSize / 1.3, lines = lay(s);
      if (k.scaled) for (s = Math.min(100, q); s > 4; s--) { lines = lay(s); if (lines.length * s * 1.15 <= q && lines.every(z => x.measureText(z).width <= w)) break; }
      x.fillStyle = css(k.textColor, 1 - k.textT); x.textBaseline = 'middle';
      x.textAlign = { Left: 'left', Right: 'right' }[k.xa] || 'center';
      const tx = { Left: l, Right: l + w }[k.xa] ?? l + w / 2, th = lines.length * s * 1.15, ty = { Top: t, Bottom: t + q - th }[k.ya] ?? t + (q - th) / 2;
      lines.forEach((z, i) => x.fillText(z, tx, ty + (i + .5) * s * 1.15));
    }
    drawGui(x, k.kids, l, t, w, q); x.restore();
  }
}
function guiMesh(g, w, q) {
  let [cw, ch] = g.class === 'BillboardGui' ? [w * 50, q * 50] : g.sizing === 'PixelsPerStud' ? [w * g.pps, q * g.pps] : g.canvas;
  const s = Math.min(1.5, 2048 / Math.max(cw, ch)), c = document.createElement('canvas');
  c.width = Math.max(1, cw * s); c.height = Math.max(1, ch * s);
  const x = c.getContext('2d'); x.scale(s, s); drawGui(x, g.kids, 0, 0, cw, ch);
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8;
  return new THREE.Mesh(new THREE.PlaneGeometry(w, q), new THREE.MeshBasicMaterial({ map: t, color: g.tint || 0xffffff, transparent: true, depthWrite: false, toneMapped: false, polygonOffset: true, polygonOffsetFactor: -2, polygonOffsetUnits: -2 }));
}
// face -> [normal, up, width index, height index]
const FACE = { Front: [[0,0,-1],[0,1,0],0,1], Back: [[0,0,1],[0,1,0],0,1], Right: [[1,0,0],[0,1,0],2,1], Left: [[-1,0,0],[0,1,0],2,1], Top: [[0,1,0],[0,0,-1],0,2], Bottom: [[0,-1,0],[0,0,1],0,2] };

window.renderPlace = (data, camPos, look, W, H, fov) => {
  const R = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
  R.setSize(W, H); R.shadowMap.enabled = true; R.shadowMap.type = THREE.PCFShadowMap;
  R.toneMapping = THREE.NeutralToneMapping; document.body.appendChild(R.domElement);
  const S = new THREE.Scene(), L = data.lighting, box = new THREE.Box3();
  // Sun: rises +X at 6h, sets -X at 18h, tilted by latitude. At night a dim moon takes over.
  const a = (L.clock - 6) / 12 * Math.PI, lat = L.lat * Math.PI / 180, day = L.clock > 6 && L.clock < 18;
  const dir = day ? new THREE.Vector3(Math.cos(a), Math.sin(a) * Math.cos(lat), Math.sin(a) * Math.sin(lat)) : new THREE.Vector3(.3, .8, .4);
  dir.normalize(); dir.y = Math.max(dir.y, .08);
  S.background = new THREE.Color(day ? 0x9cc4e8 : 0x0b1020);
  S.add(new THREE.HemisphereLight(srgb(L.outdoor.map((v, i) => Math.max(v, L.ambient[i]))), srgb(L.outdoor.map((v, i) => Math.max(v * .8, L.ambient[i]))), day ? 3.4 : .7));
  for (const p of data.parts) {
    const m = mat4(p.cf), glass = p.material === 'Glass', neon = p.material === 'Neon';
    let s = p.size.slice();
    if (p.kind === 'Ball') s = Array(3).fill(Math.min(...s));
    if (p.kind === 'Cylinder') s[1] = s[2] = Math.min(s[1], s[2]);
    if (p.meshScale) s = s.map((v, i) => v * p.meshScale[i]);
    const b = new THREE.Box3(v3(s).multiplyScalar(-.5), v3(s).multiplyScalar(.5)).applyMatrix4(m);
    if (Math.max(...s) < 1000) box.union(b);
    const holder = new THREE.Group(); holder.applyMatrix4(m); S.add(holder);
    if (p.transparency < .99) {
      const [ro, me] = MATS[p.material] || [.85, 0], see = p.transparency > 0, tex = p.kind === 'Block' ? pattern(p.material) : null;
      const o = { color: srgb(p.color), transparent: see, opacity: 1 - p.transparency, depthWrite: !see };
      const mt = neon ? new THREE.MeshBasicMaterial({ ...o, toneMapped: false }) : new THREE.MeshStandardMaterial({ ...o, map: tex, roughness: ro, metalness: Math.max(me * .5, p.reflectance * .8) });
      const mesh = new THREE.Mesh(tex ? boxUV(s) : geo[p.kind] || geo.Block, mt);
      mesh.scale.set(...s); mesh.castShadow = p.castShadow && !neon && !glass && p.transparency < .5; mesh.receiveShadow = !neon; holder.add(mesh);
    }
    for (const g of p.guis) {
      if (g.class === 'BillboardGui') {
        const w = g.size[0] + g.size[1] / 50, q = g.size[2] + g.size[3] / 50; if (!(w > 0 && q > 0)) continue;
        const bm = guiMesh(g, w, q); bm.position.set(p.cf[0], p.cf[1], p.cf[2]).add(v3(g.offset)); bm.userData.bill = true; S.add(bm); continue;
      }
      const [n, up, wi, hi] = FACE[g.face], N = v3(n), U = v3(up), gm = guiMesh(g, s[wi], s[hi]);
      gm.quaternion.setFromRotationMatrix(new THREE.Matrix4().makeBasis(U.clone().cross(N), U, N));
      gm.position.copy(N).multiply(v3(s)).multiplyScalar(.5).addScaledVector(N, .01); holder.add(gm);
    }
  }
  if (box.isEmpty()) box.set(new THREE.Vector3(-10, 0, -10), new THREE.Vector3(10, 10, 10));
  // shadow frustum follows the area in view, capped so small rooms and big maps both stay sharp
  const bs = box.getBoundingSphere(new THREE.Sphere()), rad = Math.min(bs.radius, 160), ctr = bs.radius > 160 ? v3(look) : bs.center;
  const sun = new THREE.DirectionalLight(day ? 0xfff3df : 0x8fa8ff, day ? L.brightness * 1.3 : .4);
  sun.position.copy(ctr).addScaledVector(dir, rad * 3); sun.target.position.copy(ctr); sun.castShadow = true;
  Object.assign(sun.shadow.camera, { left: -rad, right: rad, top: rad, bottom: -rad, near: .1, far: rad * 6 });
  sun.shadow.mapSize.set(4096, 4096); sun.shadow.normalBias = rad / 1200; sun.shadow.bias = -.0004; S.add(sun, sun.target);
  // WebGL forward rendering cannot take hundreds of lights: keep the 24 nearest to camera/look point
  const cam = v3(camPos), tgt = v3(look), near = l => Math.min(v3(l.pos).distanceTo(cam), v3(l.pos).distanceTo(tgt));
  const used = [...data.lights].sort((p, q) => near(p) - near(q)).slice(0, 12);
  for (const l of used) {
    const I = l.brightness * l.range * 1.5, f = v3(FACE[l.face][0]).transformDirection(mat4(l.cf));
    const o = l.class === 'PointLight' ? new THREE.PointLight(srgb(l.color), I, l.range, 1.4) : new THREE.SpotLight(srgb(l.color), I, l.range, Math.min(l.angle, 170) * Math.PI / 360, .5, 1.4);
    o.position.copy(v3(l.pos)); if (o.target) { o.target.position.copy(o.position).add(f); S.add(o.target); } S.add(o);
  }
  const C = new THREE.PerspectiveCamera(fov, W / H, .1, 10000); C.position.copy(cam); C.up.set(0, 1, 0);
  if (Math.abs(tgt.clone().sub(cam).normalize().y) > .999) C.up.set(0, 0, -1); C.lookAt(tgt);
  S.traverse(o => { if (o.userData.bill) o.quaternion.copy(C.quaternion); });
  R.render(S, C);
  return `drawn: ${R.info.render.calls} draw calls, lights ${used.length}/${data.lights.length}`;
};
window.ready = true;
