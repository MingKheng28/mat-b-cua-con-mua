// Tạo texture PBR lặp liền mạch từ ảnh AI thô.
// Dùng: node make_textures.mjs <thư mục ảnh thô> <thư mục đích>
import sharp from 'sharp';
import fs from 'node:fs';
import path from 'node:path';

const [srcDir, outDir] = process.argv.slice(2);
if (!srcDir || !outDir) {
  console.error('usage: node make_textures.mjs <src> <out>');
  process.exit(1);
}
fs.mkdirSync(outDir, { recursive: true });

const SIZE = 1024;
const NORMAL_STRENGTH = { default: 2.4, tin: 3.4, brick: 3.0, shutter: 2.8, terrazzo: 1.6, plaster: 2.0, concrete: 2.2 };
const ROUGH_BASE = { default: 0.82, tin: 0.55, terrazzo: 0.5, brick: 0.9, shutter: 0.8, plaster: 0.92, concrete: 0.78 };

const smooth = (t) => t * t * (3 - 2 * t);
const clamp01 = (v) => Math.min(1, Math.max(0, v));

async function make(name, file) {
  const img = sharp(file).resize(SIZE, SIZE, { fit: 'fill' });
  const { data } = await img.raw().toBuffer({ resolveWithObject: true });
  const ch = data.length / (SIZE * SIZE);
  const px = new Float32Array(SIZE * SIZE * 3);
  for (let i = 0; i < SIZE * SIZE; i++) {
    px[i * 3] = data[i * ch];
    px[i * 3 + 1] = data[i * ch + 1];
    px[i * 3 + 2] = data[i * ch + 2];
  }
  const at = (x, y, c) => px[(((y + SIZE) % SIZE) * SIZE + ((x + SIZE) % SIZE)) * 3 + c];

  // Làm liền mạch: lệch nửa ảnh rồi hoà trộn dần ở mép.
  const out = new Float32Array(SIZE * SIZE * 3);
  const mask = (v) => {
    const d = Math.abs(v - SIZE / 2) / (SIZE / 2);
    return smooth(clamp01((d - 0.5) / 0.45));
  };
  for (let y = 0; y < SIZE; y++) {
    const my = mask(y);
    for (let x = 0; x < SIZE; x++) {
      const m = Math.max(my, mask(x));
      const i = (y * SIZE + x) * 3;
      for (let c = 0; c < 3; c++) {
        const a = at(x, y, c);
        const b = at(x + SIZE / 2, y + SIZE / 2, c);
        out[i + c] = a + (b - a) * m;
      }
    }
  }

  // Chuẩn hoá độ sáng để vật liệu không bị cháy hoặc quá tối.
  let sum = 0;
  for (let i = 0; i < SIZE * SIZE; i++) sum += (out[i * 3] * 0.3 + out[i * 3 + 1] * 0.59 + out[i * 3 + 2] * 0.11);
  const mean = sum / (SIZE * SIZE);
  const gain = 132 / mean;
  const albedo = Buffer.alloc(SIZE * SIZE * 3);
  for (let i = 0; i < SIZE * SIZE * 3; i++) albedo[i] = Math.min(255, Math.max(0, Math.round(out[i] * gain)));

  // Bản đồ pháp tuyến và độ nhám suy từ độ sáng.
  const lum = new Float32Array(SIZE * SIZE);
  for (let i = 0; i < SIZE * SIZE; i++) lum[i] = (out[i * 3] * 0.3 + out[i * 3 + 1] * 0.59 + out[i * 3 + 2] * 0.11) / 255;
  const blur = new Float32Array(SIZE * SIZE);
  for (let y = 0; y < SIZE; y++) {
    for (let x = 0; x < SIZE; x++) {
      let acc = 0;
      for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) acc += lum[((y + dy + SIZE) % SIZE) * SIZE + ((x + dx + SIZE) % SIZE)];
      blur[y * SIZE + x] = acc / 9;
    }
  }
  const strength = NORMAL_STRENGTH[name] ?? NORMAL_STRENGTH.default;
  const normal = Buffer.alloc(SIZE * SIZE * 3);
  const rough = Buffer.alloc(SIZE * SIZE * 3);
  const roughBase = ROUGH_BASE[name] ?? ROUGH_BASE.default;
  for (let y = 0; y < SIZE; y++) {
    for (let x = 0; x < SIZE; x++) {
      const h = (xx, yy) => blur[((yy + SIZE) % SIZE) * SIZE + ((xx + SIZE) % SIZE)];
      const dx = (h(x + 1, y) - h(x - 1, y)) * strength;
      const dy = (h(x, y + 1) - h(x, y - 1)) * strength;
      const inv = 1 / Math.hypot(dx, dy, 1);
      const i = (y * SIZE + x) * 3;
      normal[i] = Math.round((-dx * inv * 0.5 + 0.5) * 255);
      normal[i + 1] = Math.round((dy * inv * 0.5 + 0.5) * 255);
      normal[i + 2] = Math.round((inv * 0.5 + 0.5) * 255);
      const r = clamp01(roughBase + (0.5 - blur[y * SIZE + x]) * 0.5);
      const rv = Math.round(r * 255);
      rough[i] = rv;
      rough[i + 1] = rv;
      rough[i + 2] = rv;
    }
  }

  const raw = (buf) => sharp(buf, { raw: { width: SIZE, height: SIZE, channels: 3 } });
  await raw(albedo).jpeg({ quality: 90 }).toFile(path.join(outDir, `${name}_albedo.jpg`));
  await raw(normal).png({ compressionLevel: 9 }).toFile(path.join(outDir, `${name}_normal.png`));
  await raw(rough).jpeg({ quality: 88 }).toFile(path.join(outDir, `${name}_rough.jpg`));
  console.log('ok', name);
}

const files = fs.readdirSync(srcDir).filter((f) => f.endsWith('.png'));
for (const f of files) {
  const name = f.replace(/^tex_/, '').replace(/_\d+_\d+\.png$/, '').replace(/\.png$/, '');
  await make(name, path.join(srcDir, f));
}
