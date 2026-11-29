(()=> {
 const token=crypto.randomUUID().replaceAll("-","");
 const text=(el,sel)=>{const n=el.querySelector(sel);return (n?.textContent||n?.getAttribute("title")||"").trim()};
 function collect(){
   const rows=[...document.querySelectorAll("ytmusic-player-queue-item")].slice(0,100);
   const tracks=rows.map((el,i)=>{
     const title=text(el,".song-title, #song-title, yt-formatted-string.song-title");
     const by=text(el,".byline, #byline, .subtitle");
     const img=el.querySelector("img");
     return {index:i,title,by,cover:img?.currentSrc||img?.src||"",current:el.hasAttribute("selected")||el.getAttribute("aria-selected")==="true"||el.getAttribute("play-button-state")==="playing"};
   }).filter(x=>x.title);
   const bar=document.querySelector("ytmusic-player-bar");
   const meta=navigator.mediaSession?.metadata;
   const current=meta?.title|| (bar?text(bar,".title, .title.ytmusic-player-bar"):"")||tracks.find(x=>x.current)?.title||"";
   return {rows,tracks,current};
 }
 let busy=false;
 async function sync(){
   if(busy)return;
   busy=true;
   try{
     const a=collect();
     if(!a.current||!a.tracks.length)return;
     const reply=await browser.runtime.sendMessage({type:"queue",token,current:a.current,tracks:a.tracks});
     if(reply?.select&&reply.select.token===token){
       const b=collect(), t=b.tracks.find(x=>x.index===reply.select.index&&x.title===reply.select.title);
       if(t&&b.current===reply.select.current){
         const el=b.rows[t.index];
         const btn=el?.querySelector("ytmusic-play-button-renderer, #play-button, .play-button");
         (btn||el)?.click();
       }
     }
   }catch(e){}finally{busy=false}
 }
 setInterval(sync,2000);sync();
})();
