(() => {
  const base='/local-offers/api/push';
  let messaging, sdk, token;
  const key='local-offers.push-token';
  async function api(path,method='GET',body){const r=await fetch(base+path,{method,credentials:'same-origin',cache:'no-store',headers:{'Content-Type':'application/json','X-Local-Offers':'1'},...(body?{body:JSON.stringify(body)}:{})});const data=await r.json();if(!r.ok)throw Error(data.error||'Could not update notifications.');return data;}
  window.localOffersPush={
    async inbox(){return JSON.stringify((await api('/inbox')).items);},
    async markRead(ids){await api('/inbox','POST',{ids:JSON.parse(ids)});},
    async offer(id){
      const response=await fetch('/local-offers/api/posts/'+encodeURIComponent(id),{cache:'no-store'});
      if(!response.ok)throw Error('This offer is no longer available.');
      return JSON.stringify((await response.json()).post);
    },
    async bind(){const saved=localStorage.getItem(key);if(saved&&Notification.permission==='granted')await api('/device','POST',{token:saved});},
    async enable(){
      if(!('Notification' in window)||!('serviceWorker' in navigator)||!('PushManager' in window))throw Error('This browser does not support push notifications. On iPhone, install this app on your Home Screen first.');
      const permission=await Notification.requestPermission();
      if(permission!=='granted')throw Error('Allow notifications in your browser settings to enable updates.');
      const config=await api('/config');if(!config.configured)throw Error('Firebase setup is awaiting the project Web app and web push key.');
      const appSdk=await import('https://www.gstatic.com/firebasejs/12.4.0/firebase-app.js');
      sdk=await import('https://www.gstatic.com/firebasejs/12.4.0/firebase-messaging.js');
      if(!await sdk.isSupported())throw Error('Push notifications are not supported in this browser.');
      const app=appSdk.getApps().find(a=>a.name==='local-offers-push')||appSdk.initializeApp(config.firebase,'local-offers-push');
      messaging=sdk.getMessaging(app);
      const registration=await navigator.serviceWorker.register('/local-offers/app_sw.js?v=4',{scope:'/local-offers/'});
      await navigator.serviceWorker.ready;
      token=await sdk.getToken(messaging,{vapidKey:config.vapidKey,serviceWorkerRegistration:registration});
      await api('/device','POST',{token});
      localStorage.setItem(key,token);
      return 'Notifications enabled for this account on this device.';
    },
    async disable(){
      let failure;
      try{const saved=token||localStorage.getItem(key);if(saved)await api('/device','DELETE',{token:saved});}catch(error){failure=error;}
      if(messaging&&sdk){await sdk.deleteToken(messaging);token=null;}
      else if('serviceWorker' in navigator){const reg=await navigator.serviceWorker.getRegistration('/local-offers/');const sub=await reg?.pushManager?.getSubscription();if(sub)await sub.unsubscribe();}
      try{localStorage.removeItem(key);}catch{}
      if(failure)throw failure;
      return 'Notifications disabled on this device.';
    }
  };
})();
