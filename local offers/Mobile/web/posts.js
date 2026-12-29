window.localOffersPosts = {
  async customerRequest(path, method, photo) {
    const file = photo == null ? undefined : this.photos.get(photo);
    if (photo != null && !file) throw new Error('Choose the photo again.');
    const response = await fetch('/local-offers/api/customer/' + path, {
      method,
      credentials: 'same-origin',
      cache: 'no-store',
      headers: {'X-Local-Offers': '1'},
      body: file
    });
    if (!response.ok) throw new Error('Could not update customer profile.');
    return JSON.stringify(await response.json());
  },
  currentLocation() {
    return new Promise((resolve, reject) => {
      if (!navigator.geolocation) {
        reject(new Error('Location unavailable'));
        return;
      }
      navigator.geolocation.getCurrentPosition(({coords}) => {
        resolve(JSON.stringify({latitude: coords.latitude, longitude: coords.longitude}));
      }, reject, {enableHighAccuracy: true, timeout: 12000, maximumAge: 0});
    });
  },
  photos:new Map(),
  async remove(id) {
    const response = await fetch('/local-offers/api/posts/' + encodeURIComponent(id), {
      method: 'DELETE',
      credentials: 'same-origin',
      headers: {'X-Local-Offers': '1'}
    });
    if (!response.ok) throw new Error('Could not delete this post.');
    return true;
  },
  async ownShop(profile) {
    const fields = profile == null ? null : JSON.parse(profile);
    if (fields) {
      for (const kind of ['avatar', 'banner']) {
        if (fields[kind] == null) continue;
        const file = this.photos.get(fields[kind]);
        if (!file) throw new Error('Please choose your photo again.');
        const dataUrl = await new Promise((resolve, reject) => {
          const reader = new FileReader();
          reader.onload = () => resolve(reader.result);
          reader.onerror = () => reject(new Error('Could not read photo.'));
          reader.readAsDataURL(file);
        });
        fields[kind] = dataUrl.split(',')[1];
      }
    }
    const response = await fetch('/local-offers/api/shops/me', {
      method: profile == null ? 'GET' : 'PUT',
      credentials: 'same-origin',
      cache: 'no-store',
      headers: {'Content-Type': 'application/json', 'X-Local-Offers': '1'},
      body: fields ? JSON.stringify(fields) : undefined
    });
    const data = await response.json();
    if (!response.ok) throw new Error(data.error || 'Could not load shop profile.');
    return JSON.stringify(data.shop);
  },
  async followShop(postId, following) {
    const response = await fetch('/local-offers/api/posts/' + encodeURIComponent(postId) + '/shop', {
      method: following ? 'PUT' : 'DELETE',
      credentials: 'same-origin',
      headers: {'X-Local-Offers': '1'}
    });
    if (!response.ok) throw new Error('Could not update follow.');
    return JSON.stringify(await response.json());
  },
  async shop(postId) {
    const response = await fetch('/local-offers/api/posts/' + encodeURIComponent(postId) + '/shop', {
      credentials: 'same-origin',
      cache: 'no-store'
    });
    if (!response.ok) throw new Error('Could not load this shop.');
    return JSON.stringify((await response.json()).shop);
  },
  async shopLookup(path) {
    const response = await fetch('/local-offers/api/shops/' + path, {
      credentials: 'same-origin',
      cache: 'no-store'
    });
    if (!response.ok) throw new Error('Could not load shops.');
    return JSON.stringify(await response.json());
  },
  async feed() {
    const response=await fetch('/local-offers/api/posts',{credentials:'same-origin',cache:'no-store'});
    if(!response.ok)throw new Error('Could not load posts. Pull down to try again.');
    return JSON.stringify((await response.json()).posts);
  },
  choose(limit) {
    return new Promise((resolve,reject)=>{
      const input=document.createElement('input'); input.type='file';input.accept='image/*';input.multiple=true;input.hidden=true;
      document.body.appendChild(input);let reading=false,done=false;
      const finish=(value,error)=>{if(done)return;done=true;input.remove();window.removeEventListener('focus',focus);error?reject(error):resolve(JSON.stringify(value));};
      const focus=()=>setTimeout(()=>{if(!reading&&!input.files?.length)finish([]);},500);
      window.addEventListener('focus',focus);input.addEventListener('cancel',()=>finish([]),{once:true});
      input.addEventListener('change',async()=>{
        reading=true;const urls=[];
        try {
          const files=Array.from(input.files||[]);
          if(files.length>limit)throw new Error(`Choose up to ${limit} photos.`);
          for(const file of files){
            if(!file.size||file.size>15*1024*1024)throw new Error('Choose photos up to 15 MB each.');
            let bitmap;
            try {bitmap=await createImageBitmap(file);}catch{throw new Error('This photo format is not supported. Choose JPEG, PNG or WebP.');}
            try {
              const scale=Math.min(1,2048/Math.max(bitmap.width,bitmap.height));
              const canvas=document.createElement('canvas');canvas.width=Math.max(1,Math.round(bitmap.width*scale));canvas.height=Math.max(1,Math.round(bitmap.height*scale));
              const context=canvas.getContext('2d');context.fillStyle='#fff';context.fillRect(0,0,canvas.width,canvas.height);context.drawImage(bitmap,0,0,canvas.width,canvas.height);
              const blob=await new Promise(resolve=>canvas.toBlob(resolve,'image/jpeg',0.88));
              if(!blob||blob.size>5*1024*1024)throw new Error('Choose a smaller photo.');
              const resized=new File([blob],'photo.jpg',{type:'image/jpeg'}),url=URL.createObjectURL(resized);
              this.photos.set(url,resized);urls.push(url);
            } finally {bitmap.close();}
          }
          finish(urls);
        }catch(error){this.release(JSON.stringify(urls));finish([],error);}
      },{once:true});
      try{input.click();}catch{finish([],new Error('Could not open your photos.'));}
    });
  },
  release(json) {for(const url of JSON.parse(json)){if(this.photos.has(url)){URL.revokeObjectURL(url);this.photos.delete(url);}}},
  async publish(json) {
    const input=JSON.parse(json), form=new FormData();
    const {photos,musicUrl,musicName,...details}=input;
    form.append('post',JSON.stringify(details));
    for(const photo of photos){
      let file=this.photos.get(photo);
      if(!file){
        if(!/^assets\/images\/add_photo_[123]\.png$/.test(photo))throw new Error('Please select your photos again.');
        const response=await fetch(new URL(`assets/${photo}`,document.baseURI));
        if(!response.ok)throw new Error('Could not load the selected photo.');
        file=new File([await response.blob()],'photo.png',{type:'image/png'});
      }
      form.append('photos',file,file.name);
    }
    if(musicUrl){
      if(!musicUrl.startsWith(`blob:${location.origin}/`))throw new Error('Please select your music again.');
      const music=await (await fetch(musicUrl)).blob();form.append('music',music,musicName||'music');
    }
    const response=await fetch('/local-offers/api/posts',{method:'POST',credentials:'same-origin',headers:{'X-Local-Offers':'1'},body:form});
    const data=await response.json();
    if(!response.ok)throw new Error(data.error||'Could not publish. Please try again.');
    return JSON.stringify(data.post);
  },
};
