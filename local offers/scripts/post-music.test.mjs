import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import vm from 'node:vm';

function setup() {
  class Events {
    listeners = {};
    addEventListener(name, fn) { (this.listeners[name] ??= new Set()).add(fn); }
    removeEventListener(name, fn) { this.listeners[name]?.delete(fn); }
    emit(name) { for (const fn of [...(this.listeners[name] ?? [])]) fn(); }
  }
  let audio, picker, changes = 0;
  const revoked = [];
  class Audio extends Events {
    paused = true; ended = false; currentTime = 0; duration = 0;
    constructor() { super(); audio = this; }
    pause() { this.paused = true; this.emit('pause'); }
    async play() { this.paused = false; this.emit('play'); }
    load() { this.currentTime = 0; this.duration = this.src ? 30 : 0; this.emit('loadedmetadata'); }
    removeAttribute() { this.src = ''; }
  }
  class Input extends Events {
    files = [];
    click() {}
    remove() { this.removed = true; }
  }
  const window = new Events();
  const context = {
    window, Audio, setTimeout, clearTimeout,
    document: { body: { appendChild() {} }, createElement() { picker = new Input(); return picker; } },
    URL: { createObjectURL: file => `blob:${file.name}`, revokeObjectURL: url => revoked.push(url) },
  };
  vm.runInNewContext(readFileSync(new URL('../Mobile/web/post_music.js', import.meta.url), 'utf8'), context);
  const music = window.localOffersMusic.create(() => changes++);
  return { music, revoked, get audio() { return audio; }, get changes() { return changes; },
    async choose(file) { const pending = music.pick(); picker.files = file ? [file] : []; picker.emit(file ? 'change' : 'cancel'); await pending; },
    get picker() { return picker; },
  };
}

test('audio selects, plays, seeks, pauses and replaces with URL cleanup', async () => {
  const s = setup();
  await s.choose({ name: 'first.mp3', type: 'audio/mpeg', size: 1000 });
  assert.equal(s.music.name, 'first.mp3');
  assert.equal(s.music.duration, 30);
  await s.music.toggle();
  assert.equal(s.music.playing, true);
  s.music.seek(99);
  assert.equal(s.music.position, 30);
  s.music.pause();
  assert.equal(s.music.playing, false);
  await s.choose({ name: 'second.wav', type: 'audio/wav', size: 1000 });
  assert.deepEqual(s.revoked, ['blob:first.mp3']);
  assert.equal(s.music.name, 'second.wav');
  s.music.clear();
  assert.equal(s.music.name, null);
  assert.deepEqual(s.revoked, ['blob:first.mp3', 'blob:second.wav']);
});

test('long songs stop at 30 seconds, seeking stays inside clip and replay restarts', async () => {
  const s = setup();
  await s.choose({ name: 'long-song.mp3', type: 'audio/mpeg', size: 1000 });
  s.audio.duration = 180;
  assert.equal(s.music.duration, 30);
  await s.music.toggle();
  s.audio.currentTime = 30.2;
  s.audio.emit('timeupdate');
  assert.equal(s.audio.paused, true);
  assert.equal(s.music.position, 30);
  await s.music.toggle();
  assert.equal(s.audio.currentTime, 0);
  s.music.seek(80);
  assert.equal(s.audio.currentTime, 30);
  s.audio.emit('seeked');
  assert.equal(s.audio.paused, true);
  s.audio.duration = 12;
  assert.equal(s.music.duration, 12);
  s.music.dispose();
});

test('cancel, invalid type and oversized files preserve existing selection', async () => {
  const s = setup();
  await s.choose({ name: 'good.mp3', type: 'audio/mpeg', size: 1000 });
  await s.choose(null);
  assert.equal(s.music.name, 'good.mp3');
  assert.equal(s.music.busy, false);
  await s.choose({ name: 'photo.png', type: 'image/png', size: 1000 });
  assert.match(s.music.error, /audio file/);
  await s.choose({ name: 'huge.mp3', type: 'audio/mpeg', size: 30 * 1024 * 1024 });
  assert.match(s.music.error, /25 MB/);
  assert.equal(s.music.name, 'good.mp3');
});

test('playback and decode errors are visible; dispose stops audio and notifications', async () => {
  const s = setup();
  await s.choose({ name: 'broken.mp3', type: 'audio/mpeg', size: 1000 });
  s.audio.emit('error');
  assert.match(s.music.error, /Unsupported or damaged/);
  s.audio.play = async () => { throw new Error('blocked'); };
  await s.music.toggle();
  assert.match(s.music.error, /could not play/);
  s.music.dispose();
  const count = s.changes;
  s.audio.emit('timeupdate');
  assert.equal(s.changes, count);
  assert.equal(s.audio.paused, true);
  assert.deepEqual(s.revoked, ['blob:broken.mp3']);
});
