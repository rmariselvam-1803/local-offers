window.localOffersAuth = {
  async session() {
    const response = await fetch('/local-offers/api/auth/me', { credentials:'same-origin', cache:'no-store' });
    if(response.status === 401) return 'null';
    if(!response.ok) throw new Error('Could not check your session.');
    const data=await response.json();
    try{await window.localOffersPush?.bind();}catch{}
    return JSON.stringify(data);
  },
  login(role) {
    if(this.pending) return Promise.reject(new Error('Google Sign-In is already open. Complete or close that window first.'));
    const auth=this; auth.pending=true;
    const requestId = crypto.randomUUID().replaceAll('-','');
    const label = 'Google';
    const url = new URL('auth/google', document.baseURI);
    url.searchParams.set('role',role); url.searchParams.set('requestId',requestId);
    const popup = window.open(url.href,'local-offers-google','popup=yes,width=480,height=680');
    if(!popup) { auth.pending=false; return Promise.reject(new Error('Allow popups for this site, then try Google Sign-In again.')); }
    return new Promise((resolve,reject) => {
      let done = false, checking = false;
      const cleanup = () => { auth.pending=false; clearInterval(timer); clearTimeout(timeout); window.removeEventListener('message',message); };
      const finish = (value,error) => { if(done)return; done=true; cleanup(); if(error)reject(error);else resolve(value); };
      const message = async event => {
        if(event.origin !== location.origin || event.source !== popup || event.data?.type !== 'local-offers-auth' || event.data?.requestId !== requestId) return;
        if(typeof event.data.error === 'string' && event.data.error) { finish(null,new Error(event.data.error)); return; }
        checking=true;
        try {
          const value=await window.localOffersAuth.session();
          if(value==='null')throw new Error(`${label} sign-in did not create a session. Please try again.`);
          finish(value);
        } catch(error) { finish(null,error); }
      };
      window.addEventListener('message',message);
      const timer=setInterval(()=>{if(popup.closed && !checking)finish(null,new Error(`${label} Sign-In was cancelled.`));},500);
      const timeout=setTimeout(()=>{finish(null,new Error(`${label} Sign-In timed out. Please try again.`));try{popup.close();}catch(_){}},180000);
    });
  },
  async phoneLogin(role,phone,password) {
    if(this.pending) throw new Error('Another sign-in is in progress. Please finish it first.');
    if(!/^\d{10}$/.test(phone)) throw new Error('Enter exactly 10 digits.');
    if(typeof password!=='string' || password.length<8 || password.length>128) throw new Error('Use a password with 8 to 128 characters.');
    this.pending=true;
    try {
      const response=await fetch('/local-offers/api/auth/phone',{method:'POST',credentials:'same-origin',
        headers:{'Content-Type':'application/json','X-Local-Offers':'1'},body:JSON.stringify({role,phone,password})});
      const data=await response.json();
      if(!response.ok)throw new Error(data.error || 'Could not continue. Please try again.');
      try{await window.localOffersPush?.bind();}catch{}
      return JSON.stringify(data);
    } finally { this.pending=false; }
  },
  async logout() {
    try{await window.localOffersPush?.disable();}catch{}
    const response=await fetch('/local-offers/api/auth/logout',{method:'POST',credentials:'same-origin',headers:{'X-Local-Offers':'1'}});
    if(!response.ok)throw new Error('Could not sign out. Check your connection and try again.');
  },
};
