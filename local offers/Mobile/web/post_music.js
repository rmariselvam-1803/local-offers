// Preview stays local; the composer uploads the selected source only on Publish.
window.localOffersMusic = {
  create(changed) {
    const audio = new Audio();
    audio.preload = 'metadata';
    let url = null, input = null, finishPicker = null, disposed = false;
    let clipTimer = null;
    const clipSeconds = 30;
    const state = {
      get sourceUrl() { return url; },
      name: null, error: null, busy: false,
      get playing() { return !audio.paused && !audio.ended; },
      get duration() { return Number.isFinite(audio.duration) ? Math.min(clipSeconds, audio.duration) : 0; },
      get position() { return Number.isFinite(audio.currentTime) ? Math.min(audio.currentTime, state.duration) : 0; },
      pick() {
        if (state.busy || disposed) return Promise.resolve();
        state.error = null;
        state.busy = true;
        notify();
        return new Promise(resolve => {
          input = document.createElement('input');
          input.type = 'file';
          input.accept = 'audio/*,.mp3,.m4a,.wav,.aac,.ogg,.webm,.flac';
          input.hidden = true;
          document.body.appendChild(input);
          const picker = input;
          const finish = () => {
            picker.remove();
            window.removeEventListener('focus', onFocus);
            if (input === picker) input = null;
            finishPicker = null;
            state.busy = false;
            notify();
            resolve();
          };
          finishPicker = finish;
          // Fallback for browsers without the file input cancel event.
          const onFocus = () => setTimeout(() => {
            if (input === picker && !picker.files?.length) finish();
          }, 500);
          window.addEventListener('focus', onFocus);
          picker.addEventListener('cancel', finish, { once: true });
          picker.addEventListener('change', () => {
            if (disposed) { finish(); return; }
            const file = picker.files?.[0];
            if (file) {
              if (!file.size || file.size > 25 * 1024 * 1024) {
                state.error = 'Choose a non-empty audio file up to 25 MB.';
              } else if (!(file.type.startsWith('audio/') || /\.(mp3|m4a|wav|aac|ogg|webm|flac)$/i.test(file.name))) {
                state.error = 'Choose an audio file (MP3, M4A, WAV or another supported format).';
              } else {
                state.clear();
                url = URL.createObjectURL(file);
                state.name = file.name;
                audio.src = url;
                audio.load();
              }
            }
            finish();
          }, { once: true });
          try { picker.click(); } catch (_) {
            state.error = 'Could not open your files. Please try again.';
            finish();
          }
        });
      },
      async toggle() {
        if (!state.name || disposed) return;
        state.error = null;
        if (!audio.paused) audio.pause();
        else {
          try {
            if (audio.ended || audio.currentTime >= state.duration) audio.currentTime = 0;
            await audio.play();
          } catch (_) {
            state.error = 'This audio could not play. Try another file or browser.';
          }
        }
        notify();
      },
      pause() { audio.pause(); },
      seek(seconds) {
        if (state.duration > 0) audio.currentTime = Math.max(0, Math.min(seconds, state.duration));
        notify();
      },
      clear() {
        audio.pause();
        audio.removeAttribute('src');
        audio.load();
        if (url) URL.revokeObjectURL(url);
        url = null;
        state.name = null;
        state.error = null;
        notify();
      },
      dispose() {
        disposed = true;
        clearTimeout(clipTimer);
        if (finishPicker) finishPicker();
        state.clear();
        for (const event of events) audio.removeEventListener(event, notify);
        audio.removeEventListener('error', onError);
      },
    };
    function notify() {
      clearTimeout(clipTimer);
      if (disposed) return;
      if (!audio.paused && state.duration > 0) {
        if (audio.currentTime >= state.duration) {
          audio.pause();
          audio.currentTime = state.duration;
        } else {
          clipTimer = setTimeout(() => {
            audio.pause();
            audio.currentTime = state.duration;
            changed();
          }, (state.duration - audio.currentTime) * 1000 / (audio.playbackRate || 1));
        }
      }
      changed();
    }
    function onError() {
      if (state.name) {
        state.error = 'Unsupported or damaged audio. Choose another file.';
        notify();
      }
    }
    const events = ['loadedmetadata', 'timeupdate', 'play', 'pause', 'ended', 'durationchange', 'seeked', 'ratechange'];
    for (const event of events) audio.addEventListener(event, notify);
    audio.addEventListener('error', onError);
    return state;
  },
};
