window.localOffersFeedSound = {
  create(onError,sourceUrl) {
    const audio = new Audio(new URL(sourceUrl || 'assets/assets/audio/post-preview.wav', document.baseURI).href);
    audio.preload = 'none';
    let disposed = false, enabled = false, timer=null;
    audio.addEventListener('timeupdate',()=>{if(audio.currentTime>=30)audio.pause();});
    return {
      update(active, muted) {
        const next = active && !muted && !disposed;
        audio.muted = muted;
        if (!next) { enabled = false; clearTimeout(timer); audio.pause(); return; }
        if (enabled && !audio.paused) return;
        enabled = true;
        if (audio.ended || audio.currentTime>=30) audio.currentTime = 0;
        clearTimeout(timer);timer=setTimeout(()=>audio.pause(),Math.max(0,(30-audio.currentTime)*1000));
        audio.play().catch(() => {
          if (!disposed && enabled) onError('Could not play post audio. Tap the speaker to try again.');
        });
      },
      dispose() { disposed = true; enabled = false; clearTimeout(timer); audio.pause(); audio.removeAttribute('src'); audio.load(); },
    };
  },
};
