self.addEventListener('install', (event) => {
  console.log('👷', 'install', event);
  self.skipWaiting();
});

self.addEventListener('activate', (event) => {
  console.log('👷', 'activate', event);
  return self.clients.claim();
});

self.addEventListener('fetch', function(event) {
    console.log('👷', 'fetch', event);
//    alert("fetch" + JSON.stringify(event));



    const url = new URL(event.request.url);
  // If this is an incoming POST request for the
  // registered "action" URL, respond to it.
    if (event.request.method === 'POST' &&
        url.pathname === '/submit') {
        event.respondWith((async () => {
            const formData = await event.request.formData();
            const link = formData.get('link') || '';
            const responseUrl = "/redirect_temp?d=" + JSON.stringify(formData);
            return Response.redirect(responseUrl, 303);
        })());
  }
    
});
