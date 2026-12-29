import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import vm from 'node:vm';

function player(sourceUrl) {
  let audio;
  class Audio extends EventTarget {
    paused = true; ended = false; currentTime = 0; plays = 0;
    constructor(src) { super(); this.src = src; audio = this; }
    play() { this.paused = false; this.plays++; return Promise.resolve(); }
    pause() { this.paused = true; }
    removeAttribute() { this.src = ''; }
    load() {}
  }
  const window = {};
  vm.runInNewContext(readFileSync(new URL('../Mobile/web/feed_sound.js', import.meta.url), 'utf8'), { window, Audio, URL, setTimeout,clearTimeout,document: { baseURI: 'http://localhost:5173/local-offers/' } });
  const sound = window.localOffersFeedSound.create(() => {},sourceUrl);
  return { sound, get audio() { return audio; } };
}

test('speaker only plays active unmuted post, mute and leaving stop playback', () => {
  const s = player();
  assert.equal(s.audio.src, 'http://localhost:5173/local-offers/assets/assets/audio/post-preview.wav');
  s.sound.update(true, true);
  assert.equal(s.audio.plays, 0);
  s.sound.update(true, false);
  assert.equal(s.audio.paused, false);
  assert.equal(s.audio.muted, false);
  s.sound.update(true, true);
  assert.equal(s.audio.paused, true);
  s.sound.update(false, false);
  assert.equal(s.audio.paused, true);
  assert.equal(s.audio.plays, 1);
  s.sound.update(true, false);
  assert.equal(s.audio.plays, 2);
  s.sound.dispose();
  assert.equal(s.audio.paused, true);
  assert.equal(s.audio.src, '');
});
test('uploaded post audio uses its own URL and stops after thirty seconds',()=>{
  const s=player('/local-offers/api/media/example');
  assert.equal(s.audio.src,'http://localhost:5173/local-offers/api/media/example');
  s.sound.update(true,false);s.audio.currentTime=30;s.audio.dispatchEvent(new Event('timeupdate'));
  assert.equal(s.audio.paused,true);s.sound.dispose();
});
