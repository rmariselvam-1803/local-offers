import { mkdirSync, writeFileSync } from 'node:fs';
// Small generated test tone, not a bundled song or a user upload.
const rate = 16000, seconds = 30, samples = rate * seconds;
const wav = Buffer.alloc(44 + samples * 2);
wav.write('RIFF'); wav.writeUInt32LE(wav.length - 8, 4); wav.write('WAVE', 8);
wav.write('fmt ', 12); wav.writeUInt32LE(16, 16); wav.writeUInt16LE(1, 20);
wav.writeUInt16LE(1, 22); wav.writeUInt32LE(rate, 24); wav.writeUInt32LE(rate * 2, 28);
wav.writeUInt16LE(2, 32); wav.writeUInt16LE(16, 34); wav.write('data', 36);
wav.writeUInt32LE(samples * 2, 40);
for (let i = 0; i < samples; i++) {
  const fade = Math.min(1, i / 800, (samples - i) / 800);
  wav.writeInt16LE(Math.round(Math.sin(2 * Math.PI * 440 * i / rate) * 1800 * fade), 44 + i * 2);
}
const folder = new URL('../Mobile/test/fixtures/', import.meta.url);
mkdirSync(folder, { recursive: true });
writeFileSync(new URL('preview-tone.wav', folder), wav);
