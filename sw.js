const CACHE_NAME='eee-v2';
const BASE_PATH=new URL('.',self.location).pathname;
const SHELL=[BASE_PATH,`${BASE_PATH}index.html`,`${BASE_PATH}manifest.webmanifest`,`${BASE_PATH}icon.svg`,`${BASE_PATH}supabase-config.js`];

self.addEventListener('install',event=>{
 event.waitUntil(caches.open(CACHE_NAME).then(cache=>cache.addAll(SHELL)));
 self.skipWaiting();
});

self.addEventListener('activate',event=>{
 event.waitUntil(caches.keys().then(keys=>Promise.all(keys.filter(key=>key!==CACHE_NAME).map(key=>caches.delete(key)))));
 self.clients.claim();
});

self.addEventListener('fetch',event=>{
 const request=event.request;
 if(request.method!=='GET')return;
 const url=new URL(request.url);
 if(url.origin!==self.location.origin)return;
 const isCourseFile=url.pathname.startsWith(`${BASE_PATH}PDFs/`)||url.pathname.startsWith(`${BASE_PATH}assigments/`);
 if(isCourseFile){
  event.respondWith(caches.open(CACHE_NAME).then(async cache=>{
   const saved=await cache.match(request);
   if(saved)return saved;
   const response=await fetch(request);
   if(response.ok)cache.put(request,response.clone());
   return response;
  }));
  return;
 }
 if(request.mode==='navigate'||SHELL.includes(url.pathname)){
  event.respondWith(fetch(request).then(response=>{
   if(response.ok)caches.open(CACHE_NAME).then(cache=>cache.put(request,response.clone()));
   return response;
   }).catch(async()=>await caches.match(request)||await caches.match(BASE_PATH)||await caches.match(`${BASE_PATH}index.html`)));
 }
});
