import busboy from 'busboy';
import { PostStore } from './post-store.mjs';

const prefix='/local-offers/api';
const MB=1024*1024;
const fail=(status,message)=>Object.assign(new Error(message),{status});
const validLocation = ({latitude, longitude}) => Number.isFinite(latitude) &&
  Math.abs(latitude) <= 90 && Number.isFinite(longitude) && Math.abs(longitude) <= 180;
function json(res,status,data) {
  res.writeHead(status,{'Content-Type':'application/json; charset=utf-8','Cache-Control':'no-store','X-Content-Type-Options':'nosniff'});
  res.end(JSON.stringify(data));
}
function sniff(bytes,kind) {
  if(kind==='photo') {
    if(bytes[0]===255&&bytes[1]===216&&bytes[2]===255)return 'image/jpeg';
    if(bytes.subarray(0,8).equals(Buffer.from([137,80,78,71,13,10,26,10])))return 'image/png';
    if(bytes.toString('ascii',0,4)==='RIFF'&&bytes.toString('ascii',8,12)==='WEBP')return 'image/webp';
  } else {
    if(bytes.toString('ascii',0,4)==='RIFF'&&bytes.toString('ascii',8,12)==='WAVE')return 'audio/wav';
    if(bytes.toString('ascii',0,4)==='OggS')return 'audio/ogg';
    if(bytes.toString('ascii',0,4)==='fLaC')return 'audio/flac';
    if(bytes[0]===255&&(bytes[1]&246)===240)return 'audio/aac';
    if(bytes.toString('ascii',0,3)==='ID3'||(bytes[0]===255&&(bytes[1]&224)===224))return 'audio/mpeg';
    if(bytes.toString('ascii',4,8)==='ftyp')return 'audio/mp4';
    if(bytes.subarray(0,4).equals(Buffer.from([26,69,223,163])))return 'audio/webm';
  }
  throw fail(400,kind==='photo'?'Choose JPEG, PNG or WebP photos.':'Choose a supported audio file.');
}
function metadata(value) {
  let input;
  try {input=JSON.parse(value);}catch{throw fail(400,'Invalid post details.');}
  if(!input||typeof input!=='object'||Array.isArray(input))throw fail(400,'Invalid post details.');
  const text=(key,max,required=false)=>{
    if(typeof input[key]!=='string'||input[key].length>max||(required&&!input[key].trim()))throw fail(400,`Enter valid ${key}.`);
    return input[key].trim();
  };
  const data={requestId:text('requestId',100,true),shop:text('shop',100,true),title:text('title',500,true),category:text('category',80,true),price:text('price',30),details:text('details',2000),startDate:text('startDate',10),endDate:text('endDate',10),showPrice:input.showPrice,showPeriod:input.showPeriod};
  if(!/^[a-zA-Z0-9_-]{16,100}$/.test(data.requestId)||typeof data.showPrice!=='boolean'||typeof data.showPeriod!=='boolean')throw fail(400,'Invalid post options.');
  const date=value=>/^\d{4}-\d{2}-\d{2}$/.test(value)&&!Number.isNaN(Date.parse(value))&&new Date(value).toISOString().slice(0,10)===value;
  if(!date(data.startDate)||!date(data.endDate)||data.endDate<data.startDate)throw fail(400,'Offer end date must be on or after its start date.');
  return data;
}
export function readUpload(req) {
  return new Promise((resolve,reject)=>{
    let parser,error=null,total=0,details=null;
    const files=[];
    try {parser=busboy({headers:req.headers,defParamCharset:'utf8',limits:{files:4,fields:1,parts:6,fieldSize:16384,fileSize:25*MB}});}
    catch {reject(fail(400,'Upload photos with the post details.'));req.resume();return;}
    const bad=message=>{error ||= fail(400,message);};
    const count=chunk=>{total+=chunk.length;if(total>39*MB)error=fail(413,'Keep all post media below 39 MB.');};
    req.on('data',count);
    parser.on('field',(name,value,info)=>{if(name!=='post'||details!==null||info.valueTruncated)bad('Invalid post details.');else details=value;});
    parser.on('file',(name,stream,info)=>{
      const kind=name==='photos'?'photo':name==='music'?'music':null;
      if(!kind)bad('Unexpected media field.');
      const file={kind,name:(info.filename||'media').replace(/[\\/\x00-\x1f]/g,'_').slice(0,160),bytes:null};
      files.push(file);
      const chunks=[];
      let size=0;
      stream.on('data',chunk=>{size+=chunk.length;if(kind==='photo'&&size>5*MB)error=fail(413,'Each photo must be 5 MB or smaller.');if(!error)chunks.push(chunk);});
      stream.on('limit',()=>{error=fail(413,'Music must be 25 MB or smaller.');});
      stream.on('error',()=>bad('Media upload was interrupted.'));
      stream.on('end',()=>{if(!error)file.bytes=Buffer.concat(chunks);});
    });
    for(const event of ['filesLimit','fieldsLimit','partsLimit'])parser.on(event,()=>bad('Upload one to three photos and at most one music file.'));
    parser.on('error',()=>bad('Invalid upload format.'));
    req.once('aborted',()=>{req.off('data',count);reject(fail(400,'Upload was interrupted.'));});
    parser.on('close',()=>{
      req.off('data',count);
      try {
        if(error)throw error;
        if(files.filter(f=>f.kind==='photo').length<1||files.filter(f=>f.kind==='photo').length>3||files.filter(f=>f.kind==='music').length>1)throw fail(400,'Upload one to three photos and at most one music file.');
        for(const file of files){if(!file.bytes.length)throw fail(400,'Media files must not be empty.');file.mime=sniff(file.bytes,file.kind);}
        resolve({data:metadata(details),files});
      }catch(error){reject(error);}
    });
    req.pipe(parser);
  });
}
export function createPostApi(config,{session,store=new PostStore(config.database),canPublish}={}) {
  let uploads=0;
  async function handle(req,res,url) {
    const customerProfile = url.pathname === `${prefix}/customer/profile`;
    const customerPhoto = url.pathname === `${prefix}/customer/photo`;
    const customerAction = url.pathname.match(/^\/local-offers\/api\/customer\/posts\/([a-f0-9-]{36})\/(liked|saved|viewed)$/);
    if (customerProfile || customerPhoto || customerAction) {
      const account = session(req);
      if (account?.role !== 'customer') {
        json(res, account ? 403 : 401, {error:'Sign in as a customer.'});
        return true;
      }
      const userId = account.user.id;
      if (customerProfile && req.method === 'GET') {
        json(res, 200, store.customerProfile(userId));
      } else if (customerPhoto && req.method === 'GET') {
        const photo = store.customerPhoto(userId,url.searchParams.get('v') ?? '');
        if (!photo) json(res,404,{error:'Photo not found.'});
        else {
          res.writeHead(200,{'Content-Type':photo.mime,'Cache-Control':'private, no-store',
            'X-Content-Type-Options':'nosniff'});
          res.end(Buffer.from(photo.bytes));
        }
      } else if (req.headers.origin !== config.origin || req.headers['x-local-offers'] !== '1') {
        json(res,403,{error:'Request origin is not allowed.'});
      } else if (customerAction && ['PUT','DELETE'].includes(req.method)) {
        const found = store.setCustomerActivity(userId,customerAction[1],customerAction[2],req.method==='PUT');
        json(res,found?200:404,found?{ok:true}:{error:'Post not found.'});
      } else if (customerPhoto && req.method === 'PUT') {
        try {
          let size = 0;
          const chunks = [];
          for await (const chunk of req) {
            size += chunk.length;
            if (size > 5 * MB) throw fail(413,'Choose a photo up to 5 MB.');
            chunks.push(chunk);
          }
          const bytes = Buffer.concat(chunks);
          json(res,200,{photoUrl:store.saveCustomerPhoto(userId,sniff(bytes,'photo'),bytes)});
        } catch (error) {
          json(res,error.status ?? 500,{error:error.status ? error.message : 'Could not save photo.'});
        }
      } else {
        json(res,405,{error:'Method not allowed.'});
      }
      return true;
    }
    const ownShop = url.pathname === `${prefix}/shops/me`;
    const search = url.pathname === `${prefix}/shops/search`;
    const publicShop = url.pathname.match(/^\/local-offers\/api\/shops\/([a-f0-9-]{36})$/);
    if(!ownShop&&!search&&!publicShop&&!url.pathname.startsWith(`${prefix}/posts`)&&!url.pathname.startsWith(`${prefix}/media/`))return false;
    res.setHeader('X-Content-Type-Options','nosniff');
    if (search || publicShop) {
      if (req.method !== 'GET') { json(res, 405, {error:'Method not allowed.'}); return true; }
      const viewerId = session(req)?.user.id ?? '';
      if (search) {
        const query = (url.searchParams.get('q') ?? '').trim();
        const mode = url.searchParams.get('mode') ?? 'shop';
        if (mode === 'nearby') {
          const latitude = Number(url.searchParams.get('lat')?.trim() || NaN);
          const longitude = Number(url.searchParams.get('lng')?.trim() || NaN);
          if (!validLocation({latitude, longitude})) json(res, 400, {error:'Invalid location.'});
          else json(res, 200, {shops:store.nearby(latitude, longitude),posts:[]});
        } else if (!query || query.length > 120 || !['shop','all','area','category'].includes(mode)) {
          json(res, 400, {error:'Enter a valid search.'});
        } else {
          json(res, 200, store.search(query, mode, viewerId));
        }
      } else {
        const shop = store.publicShop(publicShop[1], viewerId);
        json(res, shop ? 200 : 404, shop ? {shop} : {error:'Shop not found.'});
      }
      return true;
    }
    if (ownShop) {
      const account = session(req);
      if (!account || account.role !== 'owner' || (account.user.provider === 'phone' && !account.user.passwordSet)) {
        json(res, account ? 403 : 401, {error:'Sign in as a shop owner.'}); return true;
      }
      if (req.method === 'GET') {
        json(res, 200, {shop:store.shopProfile(account.user.id, account.user.id)}); return true;
      }
      if (req.method !== 'PUT') { json(res, 405, {error:'Method not allowed.'}); return true; }
      if (req.headers.origin !== config.origin || req.headers['x-local-offers'] !== '1') {
        json(res, 403, {error:'Request origin is not allowed.'}); return true;
      }
      try {
        let size = 0;
        const chunks = [];
        for await (const chunk of req) {
          size += chunk.length;
          if (size > 14 * MB) { json(res, 413, {error:'Profile is too large.'}); return true; }
          chunks.push(chunk);
        }
        let input;
        try { input = JSON.parse(Buffer.concat(chunks).toString()); }
        catch { throw fail(400,'Invalid shop profile.'); }
        const profile = {};
        if (input?.location !== undefined) {
          if (input.location !== null && (typeof input.location !== 'object' || !validLocation(input.location))) {
            throw fail(400,'Invalid shop location.');
          }
          profile.location = input.location;
        }
        for (const [field, max] of Object.entries({name:100, category:80, area:120, description:1000})) {
          const value = input?.[field];
          if (typeof value !== 'string' || value.length > max || (field === 'name' && !value.trim())) {
            throw fail(400,`Enter valid ${field}.`);
          }
          profile[field] = value.trim();
        }
        profile.images = {};
        for (const kind of ['avatar','banner']) {
          const encoded = input[kind];
          if (encoded === undefined) continue;
          if (typeof encoded !== 'string' || encoded.length > Math.ceil(5 * MB / 3) * 4 ||
              !/^[A-Za-z0-9+/]+={0,2}$/.test(encoded)) throw fail(400,'Choose a photo up to 5 MB.');
          const bytes = Buffer.from(encoded,'base64');
          if (bytes.length > 5 * MB) throw fail(400,'Choose a photo up to 5 MB.');
          profile.images[kind] = {bytes,mime:sniff(bytes,'photo')};
        }
        json(res, 200, {shop:store.saveShopProfile(account.user.id, profile)});
      } catch(error) {
        json(res,error.status||500,{error:error.status?error.message:'Could not save the shop profile.'});
      }
      return true;
    }
    if(url.pathname===`${prefix}/posts`&&req.method==='POST') {
      if(req.headers.origin!==config.origin||req.headers['x-local-offers']!=='1'){json(res,403,{error:'Request origin is not allowed.'});req.resume();return true;}
      const account=session(req);
      if(!account){json(res,401,{error:'Sign in to publish a post.'});req.resume();return true;}
      if(account.role!=='owner'||(account.user.provider==='phone'&&!account.user.passwordSet)){json(res,403,{error:'Sign in as a shop owner to publish.'});req.resume();return true;}
      if(canPublish&&!canPublish(account.user.id)){json(res,402,{error:'An active shop subscription is required to publish.'});req.resume();return true;}
      if(uploads>=2){json(res,429,{error:'Uploads are busy. Please try again shortly.'});req.resume();return true;}
      if(Number(req.headers['content-length'])>39*MB){json(res,413,{error:'Keep all post media below 39 MB.'});req.resume();return true;}
      uploads++;
      try {const {data,files}=await readUpload(req);json(res,201,{post:store.create(account.user.id,data,files)});}
      catch(error){json(res,error.status||400,{error:error.status?error.message:'Could not publish this post. Please try again.'});}
      finally {uploads--;}
      return true;
    }
    if(url.pathname===`${prefix}/posts`&&req.method==='GET'){json(res,200,{posts:store.list(50,session(req)?.user.id)});return true;}
    const shop=url.pathname.match(/^\/local-offers\/api\/posts\/([a-f0-9-]{36})\/shop$/);
    if(shop&&req.method==='GET'){
      const value=store.shopForPost(shop[1],session(req)?.user.id);
      json(res,value?200:404,value?{shop:value}:{error:'Shop not found.'});
      return true;
    }
    if(shop&&['PUT','DELETE'].includes(req.method)){
      if(req.headers.origin!==config.origin||req.headers['x-local-offers']!=='1'){
        json(res,403,{error:'Request origin is not allowed.'});return true;
      }
      const account=session(req);
      if(!account){json(res,401,{error:'Sign in to follow this shop.'});return true;}
      try {
        const stats=store.setShopFollow(shop[1],account.user.id,req.method==='PUT');
        json(res,stats?200:404,stats??{error:'Shop not found.'});
      } catch(error) {
        json(res,error.status||500,{error:error.status?error.message:'Could not update follow.'});
      }
      return true;
    }
    const post=url.pathname.match(/^\/local-offers\/api\/posts\/([a-f0-9-]{36})$/);
    if (post && req.method === 'DELETE') {
      if (req.headers.origin !== config.origin || req.headers['x-local-offers'] !== '1') {
        json(res,403,{error:'Request origin is not allowed.'}); return true;
      }
      const account = session(req);
      if (!account || account.role !== 'owner' || (account.user.provider === 'phone' && !account.user.passwordSet)) {
        json(res,account?403:401,{error:'Sign in as a shop owner.'}); return true;
      }
      const removed = store.archiveOwnedPost(post[1],account.user.id);
      json(res,removed?200:404,removed?{ok:true}:{error:'Post not found.'});
      return true;
    }
    if(post&&req.method==='GET'){const value=store.get(post[1],session(req)?.user.id);json(res,value?200:404,value?{post:value}:{error:'Post not found.'});return true;}
    const media=url.pathname.match(/^\/local-offers\/api\/media\/([a-f0-9-]{36})$/);
    if(media&&['GET','HEAD'].includes(req.method)) {
      const file=store.media(media[1]);
      if(!file){json(res,404,{error:'Media not found.'});return true;}
      const bytes=Buffer.from(file.bytes);
      res.setHeader('Content-Type',file.mime);res.setHeader('Cache-Control','no-cache');
      res.setHeader('Content-Security-Policy',"default-src 'none'; sandbox");res.setHeader('Accept-Ranges','bytes');
      const range=req.headers.range;
      let start=0,end=bytes.length-1;
      if(range){const match=/^bytes=(\d*)-(\d*)$/.exec(range);if(!match||(!match[1]&&!match[2])){res.writeHead(416,{'Content-Range':`bytes */${bytes.length}`}).end();return true;}
        if(match[1]){start=Number(match[1]);if(match[2])end=Math.min(Number(match[2]),end);}else start=Math.max(0,bytes.length-Number(match[2]));
        if(!Number.isSafeInteger(start)||!Number.isSafeInteger(end)||start>end||start>=bytes.length){res.writeHead(416,{'Content-Range':`bytes */${bytes.length}`}).end();return true;}
        res.setHeader('Content-Range',`bytes ${start}-${end}/${bytes.length}`);
      }
      res.writeHead(range?206:200,{'Content-Length':end-start+1});
      res.end(req.method==='HEAD'?undefined:bytes.subarray(start,end+1));return true;
    }
    json(res,404,{error:'Post endpoint not found.'});return true;
  }
  return {handle,close:()=>store.close()};
}
