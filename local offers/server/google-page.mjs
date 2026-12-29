// All interpolated values are JSON encoded and '<' escaped to avoid script injection.
const js = value => JSON.stringify(value).replaceAll('<', '\\u003c');
export function googlePage({ clientId, nonce, origin, requestId, role }) {
  return `<!doctype html><html lang="en"><head><meta charset="utf-8">
  <meta name="viewport" content="width=device-width,initial-scale=1">
  <title>Local Offers · Google Sign-In</title>
  <style>body{margin:0;background:#071410;color:white;font:16px system-ui;display:grid;place-items:center;min-height:100dvh}main{padding:28px;max-width:360px;text-align:center}p{color:#ced8d2;line-height:1.6}#google-button{display:flex;justify-content:center;margin:24px 0}#status{min-height:48px}a{color:#6ee7a1}</style></head>
  <body><main><h1>Local Offer Shop</h1><p>Continue as ${role === 'owner' ? 'Shop Owner' : 'Customer'}. Choose your Google account to sign in.</p>
  <div id="google-button"></div><p id="status" role="status">Loading Google Sign-In…</p>
  <p>Only your basic profile and email are requested. Gmail messages are not accessed.</p><a href="/local-offers/">Back to app</a></main>
  <script nonce="${nonce}">
  const status = document.getElementById('status');
  let sending = false;
  async function complete(result) {
    if(sending || !result.credential) return;
    sending = true; status.textContent = 'Verifying your Google account…';
    try {
      const response = await fetch('/local-offers/auth/google/complete', {
        method:'POST',credentials:'same-origin',headers:{'Content-Type':'application/json','X-Local-Offers':'1'},
        body:JSON.stringify({credential:result.credential})
      });
      const data = await response.json();
      if(!response.ok) throw new Error(data.error || 'Sign-in failed. Please try again.');
      status.textContent = 'Signed in. Returning to Local Offers…';
      if(window.opener) {
        window.opener.postMessage({type:'local-offers-auth',requestId:${js(requestId)}},${js(origin)});
        window.close();
      } else { location.replace('/local-offers/'); }
    } catch(error) { status.textContent=error.message; sending=false; }
  }
  window.googleReady = function() {
    google.accounts.id.initialize({client_id:${js(clientId)},nonce:${js(nonce)},callback:complete,auto_select:false,cancel_on_tap_outside:false});
    google.accounts.id.renderButton(document.getElementById('google-button'),{type:'standard',theme:'outline',size:'large',text:'continue_with',shape:'pill',width:300});
    status.textContent='Select your Google account above.';
  };
  setTimeout(()=>{if(!window.google?.accounts?.id)status.textContent='Google Sign-In could not load. Check your connection, browser and authorized JavaScript origin.'},12000);
  const sdk=document.createElement('script'); sdk.src='https://accounts.google.com/gsi/client'; sdk.nonce=${js(nonce)}; sdk.async=true; sdk.onload=window.googleReady; sdk.onerror=()=>{status.textContent='Google Sign-In could not load. Check your connection.'}; document.head.appendChild(sdk);
  </script>
  </body></html>`;
}
