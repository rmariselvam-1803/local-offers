self.addEventListener('install', (event) => {
  self.skipWaiting();
});

self.addEventListener('activate', (event) => {
  event.waitUntil(self.clients.claim());
});

self.addEventListener('fetch', () => {});
self.addEventListener('push', event => {
  let payload;try{payload=event.data.json();}catch{return;}
  const data=payload.data;
  if(!data||typeof data.title!=='string'||typeof data.body!=='string')return;
  event.waitUntil(self.registration.showNotification(data.title.slice(0,100),{body:data.body.slice(0,500),icon:'/local-offers/icons/Icon-192.png',tag:payload.fcmMessageId||undefined,data:{url:'/local-offers/'}}));
});
self.addEventListener('notificationclick',event=>{
  event.notification.close();
  event.waitUntil((async()=>{const windows=await self.clients.matchAll({type:'window',includeUncontrolled:true});const existing=windows.find(c=>new URL(c.url).origin===self.location.origin&&new URL(c.url).pathname.startsWith('/local-offers/'));if(existing)return existing.focus();return self.clients.openWindow('/local-offers/');})());
});
