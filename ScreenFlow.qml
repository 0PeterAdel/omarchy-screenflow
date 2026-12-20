import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtCore
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris
Item {
 id: root
 property bool shown: false
 property bool opened: shown
 property string omarchyPath: Quickshell.env("OMARCHY_PATH")
 property var shell: null
 property var manifest: null
 property var pluginRegistry: null
 property var barWidgetRegistry: null
 function open(payloadJson){shown=true;if(!startingSonora)autoLaunchAttempted=false;refreshEngine()}
 function close(){if(editLayout)finishEdit(true);sourceMenu=false;volumeOn=false;shown=false}
 function toggle(){if(shown)close();else open("{}")}
 property alias edgeEnabled:layoutPrefs.edgeEnabled
 property alias edgeStrength:layoutPrefs.edgeStrength
 property alias edgeScope:layoutPrefs.edgeScope
 property alias edgeStyle:layoutPrefs.edgeStyle
 property alias miniPlayerEnabled:layoutPrefs.miniPlayerEnabled
 property alias immersiveEnabled:layoutPrefs.immersiveEnabled
 property alias coverFlowEnabled:layoutPrefs.coverFlowEnabled
 function setCoverFlow(enabled){coverFlowEnabled=enabled;layoutPrefs.setValue("coverFlowEnabled",enabled);layoutPrefs.sync()}
 function setImmersive(enabled){immersiveEnabled=enabled;layoutPrefs.setValue("immersiveEnabled",enabled);layoutPrefs.sync()}
 readonly property bool miniVisible:miniPlayerEnabled&&!shown&&!!player&&!!player.trackTitle
 function setMiniPlayer(enabled){miniPlayerEnabled=enabled;layoutPrefs.setValue("miniPlayerEnabled",enabled);layoutPrefs.sync()}
 property var spectrumBands:Array(12).fill(0)
 readonly property var lightingStyles:["orbit","spectrum","aurora","corners"]
 function setEdgeStyle(style){if(lightingStyles.includes(style)){edgeStyle=style;layoutPrefs.setValue("edgeStyle",style);layoutPrefs.sync()}}
 function saveLighting(){layoutPrefs.setValue("edgeEnabled",edgeEnabled);layoutPrefs.setValue("edgeStrength",edgeStrength);layoutPrefs.setValue("edgeScope",edgeScope);layoutPrefs.sync()}
 function setLighting(on,strength,scope){edgeEnabled=on;edgeStrength=Math.max(.15,Math.min(1,strength));if(["screen","rail","flow","player","all"].includes(scope))edgeScope=scope;saveLighting()}
 function lights(n){return glowActive&&(edgeScope===n||(edgeScope==="all"&&n!=="screen"))}
 property bool railPerspective:true
 property bool sourceSettings:false
 property bool editLayout:false
 Settings{id:layoutPrefs;location:"file://" + Quickshell.env("HOME") + "/.config/screenflow-plugin-layout.ini";category:"Widgets";property string layoutJson:"{}";property bool autoStartSonora:false;property bool edgeEnabled:false;property real edgeStrength:.75;property string edgeScope:"screen";property string edgeStyle:"orbit";property bool miniPlayerEnabled:false;property bool immersiveEnabled:false;property bool coverFlowEnabled:true}
 function decodeLayout(raw){try{let a=JSON.parse(raw);return a&&typeof a==="object"&&!Array.isArray(a)?a:({})}catch(e){return ({})}}
 property var layoutDraft:decodeLayout(layoutPrefs.layoutJson)
 function widgetConfig(name){let a=layoutDraft[name]||{};return {dx:isFinite(a.dx)?Number(a.dx):0,dy:isFinite(a.dy)?Number(a.dy):0,s:isFinite(a.s)?Math.max(.65,Math.min(1.35,Number(a.s))):1}}
 function setWidget(name,dx,dy,s){
   if(!["clock","rail","flow","bars"].includes(name)||![dx,dy,s].every(Number.isFinite))return
   let next=Object.assign({},layoutDraft);next[name]={dx:Math.max(-2000,Math.min(2000,dx)),dy:Math.max(-1500,Math.min(1500,dy)),s:Math.max(.65,Math.min(1.35,s))}
   layoutDraft=next
 }
 function saveLayout(){layoutPrefs.layoutJson=JSON.stringify(layoutDraft);layoutPrefs.setValue("layoutJson",layoutPrefs.layoutJson);layoutPrefs.sync()}
 function startEdit(){sourceMenu=false;volumeOn=false;editLayout=true;keyTarget.forceActiveFocus()}
 function finishEdit(save){if(save)saveLayout();else layoutDraft=decodeLayout(layoutPrefs.layoutJson);editLayout=false;keyTarget.forceActiveFocus()}
 function resetWidgets(){layoutDraft=({})}

 property real audioLevel:0
 property real bassLevel:0
 property int beatSerial:0
 property real beatPower:0
 property real beatInterval:.5
 property bool desktopLightWanted:edgeEnabled&&edgeScope==="screen"&&!!player&&player.isPlaying
 property bool audioWanted:edgeEnabled&&!!player&&player.isPlaying&&(shown||desktopLightWanted)
 property bool audioFailed:false
 property bool audioFresh:false
 property bool audioLive:audioWanted&&!audioFailed
 property bool glowActive:audioLive&&audioFresh
 property real glowLevel:Math.min(1,audioLevel*.42+bassLevel*.78)
 onAudioWantedChanged:audioFailed=false
 Timer{id:audioWatchdog;interval:1000;repeat:false;onTriggered:{root.audioFresh=false;root.audioLevel=0;root.bassLevel=0;root.spectrumBands=Array(12).fill(0)}}
 property string accentMode:"album"
 property color albumAccent:"#65a8ff"
 property color edgeColor:accentMode==="album"?albumAccent:accentMode==="warm"?"#ffae69":"#65a8ff"
 Behavior on edgeColor{ColorAnimation{duration:650}}
 property var paletteTrack:{let t=webActive?webTrack:(queueData.current?queueData.current.track:null);return t&&player&&String(t.title||"")===String(player.trackTitle||"")?t:null}
 property string palettePrimary:player&&player.trackArtUrl?String(player.trackArtUrl):art(paletteTrack)
 property string paletteFallback:art(paletteTrack)||fallbackArt(paletteTrack)
 property string paletteKey:(player?player.dbusName+"|"+player.trackTitle:"")+"|"+palettePrimary+"|"+paletteFallback
 property string paletteRequested:""
 property string paletteDone:""
 function refreshPalette(){
   if((!shown&&!desktopLightWanted&&!miniVisible)||accentMode!=="album"||paletteProbe.running||paletteKey===paletteDone)return
   paletteRequested=paletteKey
   paletteProbe.command=["/usr/bin/python3",decodeURIComponent(Qt.resolvedUrl("album_palette.py").toString().replace(/^file:\/\//,"")),palettePrimary,paletteFallback]
   paletteProbe.running=true
 }
 onPaletteKeyChanged:Qt.callLater(refreshPalette)
 onAccentModeChanged:Qt.callLater(refreshPalette)
 Timer{interval:1800;repeat:true;running:(root.shown||root.desktopLightWanted||root.miniVisible)&&root.accentMode==="album";triggeredOnStart:true;onTriggered:root.refreshPalette()}
 Process{
 id:paletteProbe
 stdout:StdioCollector{id:paletteOut}
 onExited:(code,status)=>{
   if(root.paletteRequested===root.paletteKey){
     let c=paletteOut.text.trim()
     root.albumAccent=code===0&&/^#[0-9a-fA-F]{6}$/.test(c)?c:"#65a8ff"
     root.paletteDone=root.paletteRequested
   }else Qt.callLater(root.refreshPalette)
 }
 }
 function accentAlpha(a){return Qt.rgba(edgeColor.r,edgeColor.g,edgeColor.b,a)}

 onAudioLiveChanged:if(!audioLive){audioWatchdog.stop();audioFresh=false;audioLevel=0;bassLevel=0;spectrumBands=Array(12).fill(0)}
 Process {
 id:audioProbe
 running:root.audioLive
 command:["/usr/bin/python3",decodeURIComponent(Qt.resolvedUrl("audio_levels.py").toString().replace(/^file:\/\//,""))]
 stdout:SplitParser{onRead:data=>{try{let a=JSON.parse(data);if(root.audioLive&&Array.isArray(a)&&a.length===16&&a.every(Number.isFinite)){root.audioLevel=Math.max(0,Math.min(1,a[0]));root.bassLevel=Math.max(0,Math.min(1,a[1]));root.spectrumBands=a.slice(4).map(v=>Math.max(0,Math.min(1,v)));root.audioFresh=true;audioWatchdog.restart();if(a[2]>0){root.beatPower=Math.max(0,Math.min(1,a[2]));root.beatInterval=Math.max(.25,Math.min(1.25,a[3]));root.beatSerial++}}}catch(e){}}}
 onExited:(code,status)=>{root.audioFresh=false;root.audioLevel=0;root.bassLevel=0;if(root.audioWanted)root.audioFailed=true}
 }

 property string engine: decodeURIComponent(Qt.resolvedUrl("sonora-engine").toString().replace(/^file:\/\//,""))
 property string playbackMode:"auto"
 property var sonoraPlayer:Mpris.players.values.find(p=>p.dbusName==="org.mpris.MediaPlayer2.sonora")||null
 function brandGlyph(n){n=String(n).toLowerCase();for(let k of ["youtube","spotify","soundcloud","amazon","tidal","deezer"])if(n.includes(k))return k;return "music"}
 function brandIcon(n,desktopEntry){
   n=String(n||"").toLowerCase()
   let names=["youtube","spotify","apple","subsonic","jellyfin","plex","deezer","tidal","sonora","soundcloud","firefox"]
   let k=names.find(x=>n.includes(x))
   if(n==="auto"||n==="automatic")k="automatic"
   if(k)return Qt.resolvedUrl("assets/icons/"+k+".svg")
   if(desktopEntry){let p=Quickshell.iconPath(String(desktopEntry),true);if(p)return p}
   return Qt.resolvedUrl("assets/icons/music.svg")
 }
 function sessionColor(p){
   const n=externalLabel(p).toLowerCase()
   if(n.includes("spotify"))return "#1ed760"
   if(n.includes("youtube"))return "#ff174b"
   if(n.includes("apple music"))return "#fa385a"
   if(n.includes("soundcloud"))return "#ff7500"
   if(n.includes("amazon music"))return "#00b8d4"
   if(n.includes("deezer"))return "#9673fc"
   if(n.includes("vlc"))return "#ff9b2b"
   return "#88848f"
 }
 function isBrowser(p){return !!p&&/^org\.mpris\.mediaplayer2\.(firefox|chromium|chrome|brave|vivaldi|edge|opera)(\.|$)/i.test(String(p.dbusName))}
 function externalLabel(p){
   if(!p)return "External player"
   const url=String((p.metadata||{})["xesam:url"]||"")
   if(isBrowser(p)){
     const host=(url.match(/^https?:\/\/([^/:?#]+)/i)||[])[1]||""
     if(host==="music.youtube.com")return "YouTube Music Web"
     if(host==="open.spotify.com")return "Spotify Web"
     if(host==="music.apple.com")return "Apple Music Web"
     if(host==="soundcloud.com"||host==="www.soundcloud.com")return "SoundCloud Web"
     if(/^music\.amazon\./i.test(host))return "Amazon Music Web"
     if(host==="www.deezer.com"||host==="deezer.com")return "Deezer Web"
     if(host==="listen.tidal.com")return "TIDAL Web"
     return (p.identity||"Browser")+" Media"
   }
   return p.identity||String(p.dbusName).replace("org.mpris.MediaPlayer2.","")
 }
 property var webPlayers:Mpris.players.values.filter(p=>p!==sonoraPlayer&&p.canControl)
 property var webPlayer:webPlayers.find(p=>externalLabel(p)==="YouTube Music Web")||null
 property var activeSessions:Mpris.players.values.filter(p=>p.canControl&&p.isPlaying)
 property string lastPlaying:""
 property var previousPlaying:[]
 property var playingCandidate:activeSessions.find(p=>p.dbusName===lastPlaying)||activeSessions[0]||null
 function observePlayers(){
   const now=activeSessions.map(p=>p.dbusName)
   const started=now.filter(n=>previousPlaying.indexOf(n)<0)
   if(started.length)lastPlaying=started[started.length-1]
   else if(now.length&&now.indexOf(lastPlaying)<0)lastPlaying=now[0]
   if(JSON.stringify(previousPlaying)!==JSON.stringify(now))previousPlaying=now
   if((playbackMode==="web"&&!webPlayer)||(playbackMode==="sonora"&&!sonoraPlayer)||(playbackMode!=="auto"&&playbackMode!=="sonora"&&playbackMode!=="web"&&!webPlayers.some(p=>p.dbusName===playbackMode)))playbackMode="auto"
 }
 Timer{interval:350;repeat:true;running:true;triggeredOnStart:true;onTriggered:root.observePlayers()}
 property var player:playbackMode==="web"?webPlayer:playbackMode==="sonora"?sonoraPlayer:playbackMode==="auto"?(playingCandidate||Mpris.players.values.find(p=>p.canControl&&p.dbusName===lastPlaying)||sonoraPlayer||webPlayers.find(p=>p.trackTitle)||webPlayers[0]||null):webPlayers.find(p=>p.dbusName===playbackMode)||null
 readonly property bool nativeTrackActive:!!sonoraPlayer&&player===sonoraPlayer&&!!player.trackTitle
 property bool webActive:playbackMode==="web"||(playbackMode!=="auto"&&playbackMode!=="sonora")||!!player&&(!engineAvailable||player!==sonoraPlayer)
 property string playbackLabel:webActive?externalLabel(player):engineAvailable||sonoraPlayer?"Sonora":"No active player"
 property var webTrack:webActive&&player&&player.trackTitle?({id:"external-"+String(player.uniqueId),title:player.trackTitle,by:webQueue.nowPlaying?.artist||player.trackArtist,album:webQueue.nowPlaying?.album||"",cover:webQueue.nowPlaying?.cover||player.trackArtUrl}):null
 property var playbackTargets:[{mode:"auto",title:"Automatic",available:true,detail:playbackLabel,color:"#77747e"},{mode:"sonora",title:"Sonora",available:!!sonoraPlayer,detail:sonoraPlayer&&sonoraPlayer.isPlaying?"Playing":"Built-in player",color:"#77747e"}].concat(webPlayers.map(p=>({mode:p.dbusName,title:externalLabel(p),desktopEntry:p.desktopEntry||"",available:true,detail:p.isPlaying?"Playing":p.trackTitle?"Ready":"Connected",color:sessionColor(p)})))
 function selectPlayback(mode){
   if(mode!=="auto"&&mode!=="sonora"&&mode!=="web"&&!webPlayers.some(p=>p.dbusName===mode))return
   playbackMode=mode;selected=0;sourceMenu=false;volumeOn=false
 }
 onPlayerChanged:{selected=0;volumeOn=false;lyricsOn=false}
 property var providers: []
 property var hits: []
 property var currentState: ({})
 property bool favoriteKnown: engineReady&&!webActive&&!!sonoraPlayer&&player===sonoraPlayer&&!!currentState.track&&!!currentState.track.id&&typeof currentState.liked==="boolean"&&currentState.track.title===player.trackTitle&&currentState.provider===sourceName
 property bool favoritePending:favoriteProc.running
 property string libraryAdapter:decodeURIComponent(Qt.resolvedUrl("sonora_library.py").toString().replace(/^file:\/\//,""))
 // Sonora may emit stale MPRIS property notifications. Its CLI state is authoritative.
 property int transportRevision:0
 property int currentProbeRevision:0
 property bool nativeTransportRefreshPending:false
 readonly property bool nativeTransportSelected:isNativeTransport(player)
 readonly property bool nativeTransportBusy:nativeTransportSelected&&(nativeTransportWrite.running||nativeTransportRefreshPending)
 onNativeTransportSelectedChanged:{if(nativeTransportSelected){currentState=({});Qt.callLater(refreshCurrent)}else nativeTransportRefreshPending=false}
 function refreshCurrent(){if(engineReady&&!webActive&&!currentProbe.running&&!favoritePending&&!nativeTransportWrite.running){currentProbeRevision=transportRevision;currentProbe.running=true}}
 function writeNativeTransport(action,value){
   if(!nativeTransportSelected||nativeTransportBusy)return
   transportRevision++;nativeTransportRefreshPending=true
   nativeTransportWrite.command=[engine,"--json",action,value];nativeTransportWrite.running=true
 }
 Process{id:nativeTransportWrite;stdout:StdioCollector{}
 stderr:StdioCollector{id:nativeTransportErr}
 onExited:(code,status)=>{
   if(code!==0)root.message=nativeTransportErr.text.trim()||"Sonora transport update failed"
   if(root.nativeTransportSelected)Qt.callLater(root.refreshCurrent)
   else root.nativeTransportRefreshPending=false
 }}

 function toggleFavorite(){
   if(!favoriteKnown||favoritePending||cmd.running||currentProbe.running)return
   favoriteProc.command=["/usr/bin/python3",libraryAdapter,"favorite",String(currentState.track.id),String(currentState.provider),currentState.liked?"off":"on"]
   favoriteProc.running=true
 }
 Process{id:currentProbe;command:[root.engine,"--json","current"];stdout:StdioCollector{id:currentOut}
 onExited:(code,status)=>{
   if(root.currentProbeRevision!==root.transportRevision||nativeTransportWrite.running){
     if(root.nativeTransportRefreshPending&&!nativeTransportWrite.running)Qt.callLater(root.refreshCurrent)
     return
   }
   try{root.currentState=code===0?(JSON.parse(currentOut.text)||{}):({})}catch(e){root.currentState=({})}
   root.nativeTransportRefreshPending=false
 }
 }
 Process{id:favoriteProc;stdout:StdioCollector{id:favoriteOut}
 stderr:StdioCollector{id:favoriteErr}
 onExited:(code,status)=>{
   if(code===0){try{root.currentState=JSON.parse(favoriteOut.text);root.message=root.currentState.liked?"Added to favorites":"Removed from favorites"}catch(e){root.message="Favorite state unavailable"}}
   else root.message=favoriteErr.text.trim()||"Favorite update failed"
   Qt.callLater(root.refreshCurrent)
 }}
 Timer{interval:1400;repeat:true;triggeredOnStart:true;running:root.shown&&root.engineReady&&!root.webActive;onTriggered:root.refreshCurrent()}
 property bool homeMode:false
 property string homeSection:"suggested"
 property var homeData:({provider:"",suggested:[],recent:[],playlists:[]})
 property string homeRequested:""
 property string homeError:""
 property int homeRetries:0
 property var homeTracks:[]
 function syncHomeTracks(){homeTracks=homeData.provider===sourceName?(homeData[homeSection]||[]):[]}
 onHomeDataChanged:Qt.callLater(syncHomeTracks)
 onHomeSectionChanged:Qt.callLater(syncHomeTracks)
 function browseSource(){
   if(!engineReady||webActive||cmd.running||favoritePending)return
   homeMode=true;searchMode=false;selected=0;homeError="";homeRetries=0
   loadHome()
 }
 function loadHome(){
   if(!engineReady||webActive||homeProbe.running||cmd.running||!homeMode)return
   homeRequested=sourceName
   homeProbe.command=["/usr/bin/python3",libraryAdapter,"home",sourceName]
   homeProbe.running=true
 }
 function chooseHomeSection(section){if(["suggested","playlists","recent"].includes(section)){homeSection=section;selected=0}}
 function chooseInitialHome(){
   if(homeData.suggested.length)homeSection="suggested"
   else if(homeData.playlists.length)homeSection="playlists"
   else if(homeData.recent.length)homeSection="recent"
 }
 Process{id:homeProbe;stdout:StdioCollector{id:homeOut}
 stderr:StdioCollector{id:homeErr}
 onExited:(code,status)=>{
   if(root.homeRequested!==root.sourceName){Qt.callLater(root.loadHome);return}
   if(code!==0){root.homeError=homeErr.text.trim()||"Library unavailable";return}
   try{
     let data=JSON.parse(homeOut.text)
     if(data.provider!==root.sourceName)return
     let first=root.homeData.provider!==data.provider||!(root.homeData[root.homeSection]||[]).length
     root.homeData=data;root.homeError=""
     if(first)root.chooseInitialHome()
     if(!data.playlists.length&&root.homeRetries<2&&root.homeMode&&root.shown){root.homeRetries++;libraryRetry.restart()}
   }catch(e){root.homeError="Invalid library response"}
 }}
 Timer{id:libraryRetry;interval:1500;repeat:false;onTriggered:root.loadHome()}
 onSourceNameChanged:{homeTracks=[];homeData=({provider:"",suggested:[],recent:[],playlists:[]});currentState=({});if(homeMode){homeRetries=0;Qt.callLater(loadHome)}Qt.callLater(refreshCurrent)}

 property bool engineAvailable:false
 property bool engineReady:false
 property bool startingSonora:false
 property int startupChecks:0
 property bool autoLaunchAttempted:false
 function refreshEngine(){if(!engineProbe.running)engineProbe.running=true}
 function startSonora(){
   if(!engineAvailable||engineReady||startingSonora||runtimeProbe.running)return
   autoLaunchAttempted=true
   startingSonora=true
   startupChecks=0
   message="Starting Sonora..."
   Quickshell.execDetached([engine])
   startupRetry.start()
 }
 Timer{id:startupRetry;interval:1000;repeat:true;running:false;onTriggered:{
   if(root.startupChecks>=20){stop();root.startingSonora=false;root.message="Sonora did not become ready. Open Sonora to retry.";return}
   if(!runtimeProbe.running){root.startupChecks++;runtimeProbe.running=true}
 }}
 Process{id:runtimeProbe;command:[root.engine,"--json","current"];stdout:StdioCollector{}
 onExited:(code,status)=>{
   if(!root.engineAvailable)return
   if(code===0){
     root.engineReady=true;root.startingSonora=false;root.autoLaunchAttempted=false;startupRetry.stop();root.message=""
     if(root.shown)root.run(["providers"])
   }else{
     root.engineReady=false
     if(code===3){
       if(!root.startingSonora&&layoutPrefs.autoStartSonora&&!root.autoLaunchAttempted)Qt.callLater(()=>root.startSonora())
       else if(!root.startingSonora)root.message="Sonora is not running. Start it from Music sources."
     }else if(!root.startingSonora)root.message="Sonora is unavailable. Try reopening the player."
   }
 }}

 Process{id:engineProbe;command:[root.engine,"--available"];stdout:StdioCollector{id:engineProbeOut}
 onExited:(code,status)=>{
 root.engineAvailable=code===0&&engineProbeOut.text.trim()==="true"
 if(root.engineAvailable){if(!runtimeProbe.running)runtimeProbe.running=true}
 else{root.engineReady=false;root.startingSonora=false;startupRetry.stop();root.providers=[];root.hits=[];root.queueData=({current:null,upcoming:[]});root.message=""}
 }}
 property string message: ""
 property string operation: ""
 function run(a) { if(!engineReady||cmd.running||favoritePending)return; operation=a[0]; message="Working"; cmd.command=[engine,"--json"].concat(a); cmd.running=true }
 property var lyric: ({})
 property string clock: Qt.formatDateTime(new Date(),"hh:mm")
 function label(s){return ({youtube:"YouTube Music",spotify:"Spotify",apple:"Apple Music",tidal:"TIDAL",deezer:"Deezer",subsonic:"Subsonic",jellyfin:"Jellyfin",plex:"Plex"})[s]||s}
 IpcHandler {
 target:"screenflowPlugin"
 function toggle():void {if(root.editLayout)root.finishEdit(true);root.shown=!root.shown;root.sourceMenu=false;root.volumeOn=false;if(root.shown)root.refreshEngine()}
 function state():bool {return root.shown}
 function search(text:string):void {root.run(["search","--type","song","--limit","15","--",text])}
 function resultCount():int {return root.hits.length}
 function focusStatus():string {return JSON.stringify({nativeTrack:root.nativeTrackActive,web:root.webActive,engineReady:root.engineReady,shown:root.shown,follow:root.followQueue,key:root.playbackFocusKey,pending:root.playbackFocusPending,index:root.selected,currentIndex:root.tracks.findIndex(t=>root.isCurrent(t)),title:root.player?root.player.trackTitle:"",artist:root.player?root.player.trackArtist:""})}
 function setMiniPlayer(enabled:bool):void {root.setMiniPlayer(enabled)}
 function setCoverFlow(enabled:bool):void {root.setCoverFlow(enabled)}
 function coverFlowStatus():string {return JSON.stringify({enabled:root.coverFlowEnabled,visible:root.shown,selected:root.selected,cards:stage.coverStats()})}
 function setImmersive(enabled:bool):void {root.setImmersive(enabled)}
 function immersiveStatus():string {return JSON.stringify({enabled:root.immersiveEnabled,active:immersiveLoader.active,ready:!!immersiveLoader.item&&immersiveLoader.item.artworkReady,artworkMatches:!!immersiveLoader.item&&immersiveLoader.item.displayedArtwork===(root.palettePrimary||root.paletteFallback)})}
 function miniPlayerStatus():string {return JSON.stringify({enabled:root.miniPlayerEnabled,visible:miniPanel.visible,title:root.player?root.player.trackTitle:"",width:miniPanel.width,height:miniPanel.height})}
 function selectedTitle():string {return root.tracks[root.selected]?root.tracks[root.selected].title:""}
 function hide():void {if(root.editLayout)root.finishEdit(true);root.shown=false}
 function providerMenu():void {root.sourceMenu=!root.sourceMenu}
 function menuStatus():string {return JSON.stringify({visible:root.sourceMenu,appearance:root.sourceSettings,style:root.edgeStyle,scope:root.edgeScope})}
 function showMenuTab(appearance:bool):void {root.sourceSettings=appearance;root.sourceMenu=true}
 function stepCard(n:int):void {root.step(n)}
 function trackCount():int {return root.tracks.length}
 function libraryStatus():string {return JSON.stringify({mode:root.homeMode,provider:root.homeData.provider,section:root.homeSection,suggested:root.homeData.suggested.length,playlists:root.homeData.playlists.length,recent:root.homeData.recent.length,error:root.homeError,loading:homeProbe.running})}
 function openLibrary():void {root.browseSource()}
 function librarySection(section:string):void {root.chooseHomeSection(section)}
 function favoriteStatus():string {return JSON.stringify({available:root.favoriteKnown,liked:root.favoriteKnown?root.currentState.liked:null,pending:root.favoritePending})}
 function playSelected():void {root.pick(root.tracks[root.selected])}
 function playback():string {return root.player&&root.player.isPlaying?"playing":"not playing"}
 function playbackSource():string {return root.playbackLabel}
 function selectPlayback(mode:string):void {root.selectPlayback(mode)}
 function webAvailable():bool {return !!root.webPlayer}
 function webQueueCount():int {return root.webQueueReady?root.webQueue.tracks.length:0}
 function layoutState():string {return JSON.stringify({editing:root.editLayout,layout:root.layoutDraft,geometry:stage.layoutGeometry()})}
 function editWidgets(enabled:bool):void {if(enabled)root.startEdit();else root.finishEdit(true)}
 function testWidget(name:string,dx:real,dy:real,scale:real):void {if(root.editLayout)root.setWidget(name,dx,dy,scale)}
 function resetWidgetLayout():void {if(root.editLayout)root.resetWidgets()}
 function cancelWidgets():void {root.finishEdit(false)}
 function coverStatus():string {return JSON.stringify(stage.coverStats())}
 function railMode():string {return root.railPerspective?"perspective":"flat"}
 function setRailPerspective(enabled:bool):void {root.railPerspective=enabled}
 function paletteStatus():string {return JSON.stringify({mode:root.accentMode,accent:String(root.edgeColor),album:String(root.albumAccent),ready:root.paletteDone===root.paletteKey})}
 function setAccent(mode:string):void {if(["album","blue","warm"].includes(mode))root.accentMode=mode}
 function edgeStatus():string {return JSON.stringify({enabled:root.edgeEnabled,active:root.glowActive,running:audioProbe.running,failed:root.audioFailed,rms:root.audioLevel,bass:root.bassLevel,strength:root.edgeStrength,scope:root.edgeScope,level:root.glowLevel,desktop:desktopLights.visible,musicOverlay:root.shown,beats:root.beatSerial,beatPower:root.beatPower,beatInterval:root.beatInterval,style:root.edgeStyle,bands:root.spectrumBands})}
 function configureLighting(enabled:bool,strength:real,scope:string):void {root.setLighting(enabled,strength,scope)}
 function setLightingStyle(style:string):void {root.setEdgeStyle(style)}
 function currentMode():string {return root.playbackMode}
 function engineStatus():bool {return root.engineAvailable}
 function engineReadyStatus():bool {return root.engineReady}
 function detectedPlayers():string {return JSON.stringify(root.playbackTargets)}
 function transportStatus():string {return JSON.stringify({source:root.playbackLabel,shuffle:root.shuffleAvailable?root.shuffleActive:null,repeat:root.repeatState,playing:!!root.player&&root.player.isPlaying,native:root.nativeTransportSelected,pending:root.nativeTransportBusy})}
 function toggleShuffle():void {root.toggleShuffle()}
 function cycleRepeat():void {root.cycleRepeat()}
 function playbackCapabilities():string {let p=root.player;return JSON.stringify({source:root.playbackLabel,available:!!p,playPause:!!p&&p.canTogglePlaying,next:!!p&&p.canGoNext,previous:!!p&&p.canGoPrevious,seek:!!p&&p.canSeek,volume:!!p&&p.volumeSupported,shuffle:root.shuffleAvailable,repeat:root.repeatState!=="unavailable",raise:!!p&&p.canRaise})}
 }
 Process {
 id:cmd
 stdout:StdioCollector{id:out}
 stderr:StdioCollector{id:err}
 onExited:(code,status)=>{
 if(code===3){root.engineReady=false;root.message="Sonora stopped. Checking connection...";root.refreshEngine();return}
 if(code!==0){root.message=err.text.trim()||out.text.trim()||"Engine unavailable";return}
 try{let v=JSON.parse(out.text);if(root.operation==="providers"){root.providers=v;root.message="Choose a source or search";if(root.homeMode||(!root.webActive&&(!root.player||!root.player.trackTitle)&&!root.queueData.current&&!root.queueData.upcoming.length&&!root.hits.length)){root.homeMode=true;Qt.callLater(root.loadHome)}}else if(root.operation==="search"){root.homeMode=false;root.searchMode=true;root.hits=v;root.message=v.length+" results"}else{root.message="Done"}}catch(e){root.message=out.text.trim()||"Done"}
 if(root.operation==="provider"){root.hits=[];root.homeMode=true;root.searchMode=false;root.homeData=({provider:"",suggested:[],recent:[],playlists:[]});root.homeRetries=0;root.selected=0;Qt.callLater(()=>root.run(["providers"]))}
 if(root.operation==="play"){root.homeMode=false;root.searchMode=false;root.selected=0;Qt.callLater(root.refreshCurrent)}
 }
 }
 Process {id:lp;command:[root.engine,"--json","lyrics"];stdout:StdioCollector{id:lo} onExited:(code,status)=>{try{root.lyric=code===0?JSON.parse(lo.text):({})}catch(e){root.lyric=({})}}}
 Timer {interval:1000;repeat:true;running:root.shown||root.miniVisible;onTriggered:{root.clock=Qt.formatDateTime(new Date(),"hh:mm");if(root.player){root.player.positionChanged();if(root.shown&&root.engineReady&&!root.webActive&&root.lyricsOn&&root.player.trackTitle&&!lp.running)lp.running=true}}}
 Component.onCompleted:if(shown||layoutPrefs.autoStartSonora)refreshEngine()
 property bool sourceMenu:false
 property bool lyricsOn:false
 property bool volumeOn:false
 property bool searchMode:true
 property int selected:0
 property bool compactClock:false
 function step(n){if(tracks.length)selected=(selected+n%tracks.length+tracks.length)%tracks.length}
 function playPause(){if(player&&player.canTogglePlaying)player.togglePlaying();else if(!player&&tracks.length)pick(tracks[selected])}
 function nextTrack(){if(player&&player.canGoNext)player.next()}
 function previousTrack(){if(player&&player.canGoPrevious)player.previous()}
 function isNativeTransport(p){return !!p&&p===sonoraPlayer&&engineReady}
 function canShuffle(p){return !!p&&p.canControl&&(isNativeTransport(p)?typeof currentState.shuffle==="boolean":p.shuffleSupported)}
 function canRepeat(p){return !!p&&p.canControl&&(isNativeTransport(p)?["off","all","one"].includes(currentState.repeat):p.loopSupported)}
 function repeatMode(p){if(!canRepeat(p))return "unavailable";if(isNativeTransport(p))return currentState.repeat;if(p.loopState===MprisLoopState.Playlist)return "all";if(p.loopState===MprisLoopState.Track)return "one";if(p.loopState===MprisLoopState.None)return "off";return "unavailable"}
 function shuffleMode(p){return canShuffle(p)&&(isNativeTransport(p)?currentState.shuffle:p.shuffle)}
 function toggleShuffle(){let p=player;if(!canShuffle(p)||nativeTransportBusy)return;if(isNativeTransport(p))writeNativeTransport("shuffle",shuffleMode(p)?"off":"on");else p.shuffle=!p.shuffle}
 function cycleRepeat(){let p=player;let mode=repeatMode(p);if(mode==="unavailable"||nativeTransportBusy)return;let next=mode==="off"?"all":mode==="all"?"one":"off";if(isNativeTransport(p))writeNativeTransport("repeat",next);else p.loopState=next==="all"?MprisLoopState.Playlist:next==="one"?MprisLoopState.Track:MprisLoopState.None}
 readonly property bool shuffleAvailable:canShuffle(player)
 readonly property bool shuffleActive:shuffleMode(player)
 readonly property string repeatState:repeatMode(player)
 function seekBy(n){if(player&&player.canSeek)player.position=Math.max(0,Math.min(player.length,player.position+n))}
 function volumeBy(n){if(player&&player.volumeSupported)player.volume=Math.max(0,Math.min(1,player.volume+n))}
 function dismiss(){if(editLayout){finishEdit(true);return}if(sourceMenu||volumeOn){sourceMenu=false;volumeOn=false;return}if(query.activeFocus){keyTarget.forceActiveFocus();return}shown=false}
 function handleKey(e){
   if(editLayout){if(e.key===Qt.Key_Escape){finishEdit(true);e.accepted=true}return}
   const ctrl=!!(e.modifiers & Qt.ControlModifier)
   const shift=!!(e.modifiers & Qt.ShiftModifier)
   if(e.modifiers & (Qt.AltModifier|Qt.MetaModifier))return
   if(e.key===Qt.Key_MediaNext){if(!e.isAutoRepeat)nextTrack()}
   else if(e.key===Qt.Key_MediaPrevious){if(!e.isAutoRepeat)previousTrack()}
   else if(e.key===Qt.Key_MediaTogglePlayPause){if(!e.isAutoRepeat)playPause()}
   else if(e.key===Qt.Key_MediaPlay){if(!e.isAutoRepeat&&player&&player.canTogglePlaying&&!player.isPlaying)player.togglePlaying()}
   else if(e.key===Qt.Key_MediaPause){if(!e.isAutoRepeat&&player&&player.canTogglePlaying&&player.isPlaying)player.togglePlaying()}
   else if(query.activeFocus)return
   else if(e.key===Qt.Key_Space&&!ctrl&&!shift){if(!e.isAutoRepeat)playPause()}
   else if(e.key===Qt.Key_Left){if(ctrl){if(!e.isAutoRepeat)previousTrack()}else if(shift)seekBy(-5);else step(-1)}
   else if(e.key===Qt.Key_Right){if(ctrl){if(!e.isAutoRepeat)nextTrack()}else if(shift)seekBy(5);else step(1)}
   else if(e.key===Qt.Key_Up){if(ctrl)volumeBy(.05);else step(-1)}
   else if(e.key===Qt.Key_Down){if(ctrl)volumeBy(-.05);else step(1)}
   else if(e.key===Qt.Key_Home&&!ctrl){selected=0}
   else if(e.key===Qt.Key_End&&!ctrl){if(tracks.length)selected=tracks.length-1}
   else if(e.key===Qt.Key_PageUp){step(-5)}
   else if(e.key===Qt.Key_PageDown){step(5)}
   else if(e.key===Qt.Key_Return||e.key===Qt.Key_Enter){if(!e.isAutoRepeat)pick(tracks[selected])}
   else return
   e.accepted=true
 }
 function sourceColor(s){return ({youtube:"#ff174b",spotify:"#1ed760",apple:"#fa385a",tidal:"#e4e4e4",deezer:"#a782ff",jellyfin:"#b480fc",plex:"#e7b64c",subsonic:"#ed803d"})[s]||"#aaaaaa"}
 property var queueData:({current:null,upcoming:[]})
 property string queueSnapshot:""
 function trackKey(t){return t?String(t.id||t.link||((t.title||"")+"|"+artist(t))):""}
 function updateQueue(raw){
   let incoming=JSON.parse(raw)
   if(!incoming||!Array.isArray(incoming.upcoming))return
   const snapshot=JSON.stringify(incoming)
   if(snapshot===queueSnapshot)return
   const selectedKey=trackKey(tracks[selected])
   queueSnapshot=snapshot;queueData=incoming
   if(selectedKey){const index=tracks.findIndex(t=>trackKey(t)===selectedKey);if(index>=0)selected=index;else if(followQueue)requestPlaybackFocus()}
 }
 function isCurrent(t){return !!(player&&t&&t.kind!=="playlist"&&player.trackTitle&&t.title===player.trackTitle&&(!artist(t)||!player.trackArtist||artist(t)===player.trackArtist))}
 function gestureSteps(delta,threshold){if(!isFinite(delta)||!isFinite(threshold)||threshold<=0)return 0;return Math.max(-4,Math.min(4,Math.round(-delta/threshold)))}
 property string queueBridge:decodeURIComponent(Qt.resolvedUrl("browser-bridge/native_host.py").toString().replace(/^file:\/\//,""))
 property var webQueue:({})
 property bool webQueueReady:webActive&&playbackLabel==="YouTube Music Web"&&!!player&&String(webQueue.current||"").trim().toLowerCase()===String(player.trackTitle||"").trim().toLowerCase()&&Array.isArray(webQueue.tracks)&&webQueue.tracks.length>0
 property var webPlaylist:webActive&&playbackLabel==="YouTube Music Web"&&webQueue.playlist&&String(webQueue.current||"").trim().toLowerCase()===String(player?.trackTitle||"").trim().toLowerCase()?webQueue.playlist:null
 property var webTracks:webQueueReady?webQueue.tracks:(webTrack?[webTrack]:[])
 Process{id:webQueueRead;stdout:StdioCollector{id:wqr}
 onExited:(code,status)=>{try{let v=code===0?JSON.parse(wqr.text):({});if(JSON.stringify(v)!==JSON.stringify(root.webQueue))root.webQueue=v}catch(e){root.webQueue=({})}}
 }
 Timer{interval:1600;repeat:true;triggeredOnStart:true;running:root.shown&&root.webActive&&root.playbackLabel==="YouTube Music Web";onTriggered:{if(!webQueueRead.running&&root.player){webQueueRead.command=[root.queueBridge,"read",root.player.trackTitle];webQueueRead.running=true}}}
 Process{id:webQueueSelect;stdout:StdioCollector{} onExited:(code,status)=>{if(code!==0)root.message="Web queue changed; try again"}}
 property var tracks:webActive?webTracks:homeMode?homeTracks:searchMode&&hits.length?hits:(queueData.current?[queueData.current.track].concat(queueData.upcoming.map(x=>x.track)):queueData.upcoming.map(x=>x.track))
 property string sourceName:(providers.find(p=>p.current)||{slug:"youtube"}).slug
 function artist(t){return t?(t.by||(t.artists||[]).join(", ")||""):""}
 function trackSubtitle(t){if(!t)return "";let parts=[];let by=artist(t),album=String(t.album||"").trim(),duration=String(t.duration||"").trim();if(by)parts.push(by);if(album&&album.toLowerCase()!==by.toLowerCase())parts.push(album);if(duration)parts.push(duration);return parts.join(" · ")}
 function fallbackArt(t){return !webActive&&sourceName==="youtube"&&t&&/^[A-Za-z0-9_-]{11}$/.test(t.id||"")?"https://i.ytimg.com/vi/"+t.id+"/hqdefault.jpg":""}
 function art(t){return !t?"":t.kind==="playlist"&&!t.cover?String(Qt.resolvedUrl("assets/icons/playlist.svg")):t.cover?t.cover:isCurrent(t)&&player.trackArtUrl?player.trackArtUrl:sourceName==="youtube"&&t.kind==="song"&&/^[A-Za-z0-9_-]{11}$/.test(t.id||"")?"https://i.ytimg.com/vi/"+t.id+"/hqdefault.jpg":""}
 function pick(t){if(!t)return;if(!webActive&&t.provider&&t.provider!==sourceName){message="Music source changed; refresh";return}if(webActive){if(webQueueReady&&t.index!==undefined&&!webQueueSelect.running){if(t.current||t.title===player.trackTitle){if(!player.isPlaying&&player.canTogglePlaying)player.togglePlaying()}else{webQueueSelect.command=[queueBridge,"select",webQueue.token,String(t.index),t.title,webQueue.current];webQueueSelect.running=true}}else if(!webQueueReady&&player&&!player.isPlaying&&player.canTogglePlaying)player.togglePlaying();return}if(t.link)run(["play",t.link]);else if(sourceName==="youtube"&&/^[A-Za-z0-9_-]{11}$/.test(t.id||""))run(["play","https://music.youtube.com/watch?v="+t.id]);else run(["play","--search",t.title+" "+artist(t)])}
 Process {id:qp;command:[root.engine,"--json","queue"];stdout:StdioCollector{id:qo} onExited:(code,status)=>{if(code===0)try{root.updateQueue(qo.text)}catch(e){}}}
 Timer{interval:1600;running:root.shown&&root.engineReady&&!root.webActive;repeat:true;triggeredOnStart:true;onTriggered:if(!qp.running)qp.running=true}
 onHitsChanged:selected=0
 // Follow actual playback on track changes or reopening; preserve manual browsing between events.
 readonly property bool followQueue:webActive||(!homeMode&&!(searchMode&&hits.length))
 readonly property string playbackFocusKey:player&&player.trackTitle?JSON.stringify([player.dbusName,String((player.metadata||{})["mpris:trackid"]||""),player.trackTitle,player.trackArtist]):""
 property bool playbackFocusPending:true
 function requestPlaybackFocus(){playbackFocusPending=true;Qt.callLater(root.syncPlaybackFocus)}
 // Keep the focus request pending until the asynchronously refreshed queue contains the current track.
 function syncPlaybackFocus(){if(!followQueue||!playbackFocusPending||!playbackFocusKey)return;const i=tracks.findIndex(t=>isCurrent(t));if(i<0)return;selected=i;playbackFocusPending=false}
 // The overlay can be closed while a track is started from Sonora itself.
 // An explicit library/search view remains browsable while the overlay is open.
 function showSonoraQueue(){
   if(!nativeTrackActive)return
   homeMode=false;searchMode=false
   requestPlaybackFocus()
 }
 function focusOnOpen(){
   if(nativeTrackActive)showSonoraQueue()
   else requestPlaybackFocus()
 }
 onNativeTrackActiveChanged:if(nativeTrackActive&&shown)showSonoraQueue()
 onPlaybackFocusKeyChanged:requestPlaybackFocus()
 onFollowQueueChanged:if(followQueue)requestPlaybackFocus()
 onShownChanged:if(shown)focusOnOpen()
 onTracksChanged:Qt.callLater(()=>{if(root.selected>=root.tracks.length)root.selected=0;root.syncPlaybackFocus()})
 component Ink:Text{textFormat:Text.PlainText;color:"#f4efed";font.family:"sans-serif";elide:Text.ElideRight}
 component Glass:Rectangle{id:glass;radius:18;color:"#a3222022";border.width:1;border.color:"#3bffffff";gradient:Gradient{GradientStop{position:0;color:Qt.lighter(glass.color,1.38)} GradientStop{position:.45;color:glass.color} GradientStop{position:1;color:Qt.darker(glass.color,1.12)}}}
 component BrandMark:Item{
 id:mark;property string name:"";property string desktopEntry:"";property bool loaded:artIcon.status===Image.Ready||fallbackIcon.status===Image.Ready
 Image{id:artIcon;anchors.fill:parent;source:root.brandIcon(mark.name,mark.desktopEntry);fillMode:Image.PreserveAspectFit;smooth:true;sourceSize.width:48;sourceSize.height:48;visible:status===Image.Ready}
 Image{id:fallbackIcon;anchors.fill:parent;visible:artIcon.status===Image.Error;source:visible?Qt.resolvedUrl("assets/icons/music.svg"):"";fillMode:Image.PreserveAspectFit;smooth:true}
 }
 component CyclePicker:Rectangle{
 id:picker
 property var values:[]
 property var labels:[]
 property string current:""
 property real u:1
 readonly property int currentIndex:Math.max(0,values.indexOf(current))
 signal chosen(string value)
 implicitHeight:30*u;radius:8*u;color:"#252e39";border.width:1;border.color:"#465364"
 function advance(delta){if(values.length)chosen(values[(currentIndex+delta+values.length)%values.length])}
 RowLayout{anchors.fill:parent;anchors.margins:2*picker.u;spacing:2*picker.u
 Tool{text:"‹";Layout.preferredWidth:26*picker.u;Layout.fillHeight:true;hint:"Previous option";onClicked:picker.advance(-1)}
 Ink{Layout.fillWidth:true;text:picker.labels[picker.currentIndex]||"";font.pixelSize:11*picker.u;font.weight:Font.Medium;horizontalAlignment:Text.AlignHCenter;verticalAlignment:Text.AlignVCenter}
 Tool{text:"›";Layout.preferredWidth:26*picker.u;Layout.fillHeight:true;hint:"Next option";onClicked:picker.advance(1)}
 }
 }
 component GlassToggle:Switch{
 id:sw;property real u:1
 implicitWidth:36*u;implicitHeight:22*u;padding:0
 indicator:Rectangle{x:sw.leftPadding;y:(sw.height-height)/2;width:34*sw.u;height:18*sw.u;radius:height/2;color:sw.checked?root.edgeColor:"#3a4350";border.width:1;border.color:sw.checked?Qt.lighter(root.edgeColor,1.25):"#596473"
 Behavior on color{ColorAnimation{duration:130}}
 Rectangle{x:sw.checked?parent.width-width-2*sw.u:2*sw.u;anchors.verticalCenter:parent.verticalCenter;width:14*sw.u;height:width;radius:width/2;color:"#f6f7fa";Behavior on x{NumberAnimation{duration:140;easing.type:Easing.OutCubic}}}
 }
 contentItem:Item{}
 background:Item{}
 HoverHandler{cursorShape:Qt.PointingHandCursor}
 }
 component Tool:Button{
 id:b;property string glyph:"";property url iconSource:"";property color textTone:"#f5efed";property bool transportActive:false;property string hint:({prev:"Previous track · Ctrl+Left",next:"Next track · Ctrl+Right",play:"Play · Space",pause:"Pause · Space",shuffle:"Shuffle",repeat:"Repeat",youtube:"Music sources",more:"Music sources",lyrics:"Lyrics",queue:"Switch search / queue",volume:"Volume · Ctrl+Up/Down"})[glyph]||"";implicitWidth:30;implicitHeight:30;padding:3;focusPolicy:Qt.TabFocus
 ToolTip.visible:b.hovered&&!!b.hint
 ToolTip.delay:650
 ToolTip.text:b.hint
 HoverHandler{cursorShape:b.enabled?Qt.PointingHandCursor:Qt.ArrowCursor}
 contentItem:Item{Glyph{anchors.centerIn:parent;width:14;height:14;visible:!!b.glyph&&!String(b.iconSource);glyph:b.glyph;ink:b.enabled?(b.transportActive?root.edgeColor:"#f5efed"):"#66ffffff"} Image{anchors.centerIn:parent;width:16;height:16;source:b.iconSource;fillMode:Image.PreserveAspectFit;smooth:true;visible:!!String(b.iconSource)} Text{anchors.fill:parent;visible:!b.glyph&&!String(b.iconSource);text:b.text;color:b.enabled?b.textTone:"#66ffffff";font.pixelSize:13;horizontalAlignment:Text.AlignHCenter;verticalAlignment:Text.AlignVCenter}}
 background:Rectangle{radius:16;color:b.down?"#55ffffff":b.hovered?"#28ffffff":b.transportActive&&b.enabled?root.accentAlpha(.18):"transparent";border.width:b.visualFocus?1:0;border.color:"#bfffffff"}
 }
 PanelWindow{
 id:desktopLights
 // Independent visual-only layer, not the interactive music overlay.
 visible:root.desktopLightWanted&&root.glowActive
 anchors{left:true;right:true;top:true;bottom:true}
 exclusionMode:ExclusionMode.Ignore
 WlrLayershell.layer:WlrLayer.Overlay
 WlrLayershell.namespace:"screenflow-edge-light"
 WlrLayershell.keyboardFocus:WlrKeyboardFocus.None
 mask:Region{width:0;height:0}
 color:"transparent"
 Loader{anchors.fill:parent;active:desktopLights.visible&&root.edgeStyle==="orbit"
 sourceComponent:Component{DesktopEdgeFlow{active:desktopLights.visible;level:root.glowLevel;strength:root.edgeStrength;colorTone:root.edgeColor;beatSerial:root.beatSerial;beatPower:root.beatPower;beatInterval:root.beatInterval}}}
 Loader{anchors.fill:parent;active:desktopLights.visible&&root.edgeStyle!=="orbit"
 sourceComponent:Component{DesktopEdgeStyles{active:desktopLights.visible;mode:root.edgeStyle;strength:root.edgeStrength;tone:root.edgeColor;bands:root.spectrumBands;bass:root.bassLevel;rms:root.audioLevel;beatSerial:root.beatSerial;beatPower:root.beatPower}}}
 }
 PanelWindow{
 id:miniPanel
 visible:root.miniVisible
 anchors{top:true;right:true}
 margins{top:48;right:18}
 implicitWidth:366;implicitHeight:78
 exclusionMode:ExclusionMode.Ignore
 WlrLayershell.layer:WlrLayer.Top
 WlrLayershell.namespace:"screenflow-mini"
 WlrLayershell.keyboardFocus:WlrKeyboardFocus.None
 color:"transparent"
 Glass{id:miniGlass;anchors.fill:parent;radius:18;color:"#f0252932"
 Rectangle{anchors.left:parent.left;anchors.right:parent.right;anchors.top:parent.top;anchors.margins:12;height:1;color:"#4dffffff"}
 RowLayout{anchors.left:parent.left;anchors.right:parent.right;anchors.top:parent.top;anchors.leftMargin:10;anchors.rightMargin:8;anchors.topMargin:10;height:48;spacing:3
 AlbumArt{Layout.preferredWidth:46;Layout.preferredHeight:46;radius:9;url:root.player?root.player.trackArtUrl:""}
 ColumnLayout{Layout.fillWidth:true;Layout.minimumWidth:0;spacing:3
 Ink{Layout.fillWidth:true;text:root.player?root.player.trackTitle:"";font.pixelSize:12;font.weight:Font.DemiBold}
 Ink{Layout.fillWidth:true;text:root.player?root.player.trackArtist:"";font.pixelSize:10;color:"#bcc8d2"}
 }
 Tool{Layout.preferredWidth:25;Layout.preferredHeight:30;glyph:"prev";enabled:!!root.player&&root.player.canGoPrevious;onClicked:root.previousTrack()}
 Tool{Layout.preferredWidth:30;Layout.preferredHeight:30;glyph:root.player&&root.player.isPlaying?"pause":"play";enabled:!!root.player&&root.player.canTogglePlaying;onClicked:root.playPause()}
 Tool{Layout.preferredWidth:25;Layout.preferredHeight:30;glyph:"next";enabled:!!root.player&&root.player.canGoNext;onClicked:root.nextTrack()}
 Tool{Layout.preferredWidth:24;text:"↗";hint:"Open ScreenFlow";onClicked:root.open("{}")}
 Tool{Layout.preferredWidth:22;text:"×";hint:"Disable mini player";onClicked:root.setMiniPlayer(false)}
 }
 Rectangle{anchors.left:parent.left;anchors.right:parent.right;anchors.bottom:parent.bottom;anchors.leftMargin:12;anchors.rightMargin:12;anchors.bottomMargin:9;height:3;radius:2;color:"#37ffffff"
 Rectangle{height:parent.height;radius:2;color:root.edgeColor;width:parent.width*(root.player&&root.player.length>0?Math.max(0,Math.min(1,root.player.position/root.player.length)):0);Behavior on width{NumberAnimation{duration:200}}}
 }
 }
 }
 PanelWindow{
 visible:root.shown
 anchors{left:true;right:true;top:true;bottom:true}
 exclusionMode:ExclusionMode.Ignore
 WlrLayershell.layer:WlrLayer.Overlay
 WlrLayershell.namespace:"screenflow-glass"
 WlrLayershell.keyboardFocus:root.shown?WlrKeyboardFocus.Exclusive:WlrKeyboardFocus.None
 color:"transparent"
 MouseArea{anchors.fill:parent;onClicked:{if(root.sourceMenu||root.volumeOn){root.sourceMenu=false;root.volumeOn=false}else if(!root.editLayout)root.shown=false}}
 FocusScope{
 id:stage;anchors.fill:parent;focus:true
 Keys.priority:Keys.AfterItem
 Keys.onPressed:event=>root.handleKey(event)
 Item{id:keyTarget;focus:true;width:0;height:0}
 Loader{id:immersiveLoader;anchors.fill:parent;z:-1;active:root.shown&&root.immersiveEnabled;sourceComponent:Component{ImmersiveBackdrop{artwork:root.palettePrimary||root.paletteFallback;accent:root.albumAccent;pulse:root.glowActive?root.glowLevel:0}}}
 Shortcut{sequence:"Esc";enabled:root.shown;autoRepeat:false;onActivated:root.dismiss()}
 Shortcut{sequence:"Ctrl+I";enabled:root.shown&&!root.editLayout&&!query.activeFocus;autoRepeat:false;onActivated:root.setImmersive(!root.immersiveEnabled)}
 Shortcut{sequence:"Ctrl+E";enabled:root.shown;autoRepeat:false;onActivated:if(root.editLayout)root.finishEdit(true);else root.startEdit()}
 Shortcut{sequence:"Ctrl+F";enabled:root.shown&&!root.editLayout;autoRepeat:false;onActivated:{if(root.engineReady&&!root.webActive){query.forceActiveFocus();query.selectAll()}}}
 Shortcut{sequence:"Ctrl+Right";enabled:root.shown&&!root.editLayout&&!query.activeFocus;autoRepeat:false;onActivated:root.nextTrack()}
 Shortcut{sequence:"Ctrl+Left";enabled:root.shown&&!root.editLayout&&!query.activeFocus;autoRepeat:false;onActivated:root.previousTrack()}
 Connections{target:root;function onShownChanged(){if(root.shown)Qt.callLater(()=>keyTarget.forceActiveFocus())}}
 Component.onCompleted:if(root.shown)Qt.callLater(()=>keyTarget.forceActiveFocus())
 property real u:Math.min(width/1536,height/960)
 property real cx:width*.53
 function itemFor(n){return ({clock:side,rail:rail,flow:flow,bars:bars})[n]}
 function baseX(n){return n==="clock"||n==="rail"?width*.115:n==="flow"?cx-310*u:cx-284*u}
 function baseY(n){return n==="clock"?height*.105:n==="rail"?height*.105+204*u:n==="flow"?height*.37:height*.37+286*u}
 function widgetScale(n,w,h){let a=root.widgetConfig(n).s;return Math.max(.1,Math.min(a,(width-16)/Math.max(1,w),(height-16)/Math.max(1,h)))}
 function clampPos(v,limit,size){return Math.max(8,Math.min(Math.max(8,limit-size-8),v))}
 function wx(n,w,k){return clampPos(baseX(n)+root.widgetConfig(n).dx*u,width,w*k)}
 function wy(n,h,k){return clampPos(baseY(n)+root.widgetConfig(n).dy*u,height,h*k)}
 function moveWidget(n,x,y){let a=root.widgetConfig(n);root.setWidget(n,(x-baseX(n))/u,(y-baseY(n))/u,a.s)}
 function resizeWidget(n,k){let a=root.widgetConfig(n);root.setWidget(n,a.dx,a.dy,k)}
 function layoutGeometry(){let r={};for(let n of ["clock","rail","flow","bars"]){let w=itemFor(n);r[n]={x:w.x,y:w.y,width:w.width*w.scale,height:w.height*w.scale,scale:w.scale}}return r}

 function coverStats(){let total=0,ready=0;for(let i=0;i<coverRepeater.count;i++){let c=coverRepeater.itemAt(i);if(c&&Math.abs(c.delta)<=(root.coverFlowEnabled?2:1)){total++;if(c.artworkReady)ready++}}return {visible:total,ready:ready}}
 Item{
 id:side;width:225*stage.u;height:194*stage.u;transformOrigin:Item.TopLeft;scale:stage.widgetScale("clock",width,height);x:stage.wx("clock",width,scale);y:stage.wy("clock",height,scale)
 Column{id:clockStack;anchors.centerIn:parent;width:parent.width;spacing:3*stage.u
 Ink{id:clockText;width:parent.width;text:root.clock;font.family:"sans-serif";font.weight:Font.Bold;font.pixelSize:88*stage.u;fontSizeMode:Text.HorizontalFit;minimumPixelSize:24;horizontalAlignment:Text.AlignHCenter;elide:Text.ElideNone;color:"#f5f2ef"}
 Ink{width:parent.width;text:Qt.formatDateTime(new Date(),"dddd, d MMMM");font.family:"sans-serif";font.weight:Font.DemiBold;font.pixelSize:15*stage.u;fontSizeMode:Text.HorizontalFit;minimumPixelSize:9;horizontalAlignment:Text.AlignHCenter;elide:Text.ElideNone;color:"#ece7e3"}
 }
 }
 Item{
 id:rail
 width:214*stage.u;height:Math.max(160*stage.u,stage.height*.76-204*stage.u);transformOrigin:Item.TopLeft;scale:stage.widgetScale("rail",width,height);x:stage.wx("rail",width,scale);y:stage.wy("rail",height,scale)
 transform:Rotation{origin.x:0;origin.y:rail.height*.32;axis{x:0;y:1;z:0}angle:root.railPerspective?12:0;Behavior on angle{NumberAnimation{duration:300;easing.type:Easing.OutCubic}}}
 Rectangle{anchors.fill:parent;anchors.margins:-4*stage.u;radius:13*stage.u;color:"#85131a22";border.width:1;border.color:"#35ffffff"
 gradient:Gradient{GradientStop{position:0;color:"#a52f3944"} GradientStop{position:.32;color:"#981a232d"} GradientStop{position:1;color:"#87101720"}}
 Rectangle{anchors.left:parent.left;anchors.right:parent.right;anchors.top:parent.top;anchors.margins:9*stage.u;height:1;color:"#48ffffff"}
 }
 EdgeGlow{anchors.fill:parent;cornerRadius:14*stage.u;active:root.lights("rail");level:root.glowLevel*root.edgeStrength;colorTone:root.edgeColor}
 Rectangle{anchors.right:parent.right;anchors.top:parent.top;anchors.bottom:parent.bottom;anchors.topMargin:34*stage.u;anchors.bottomMargin:12*stage.u;width:1;color:"#13ffffff"}
 ColumnLayout{anchors.fill:parent;spacing:6*stage.u
 RowLayout{Layout.fillWidth:true;spacing:5*stage.u
 AlbumArt{Layout.preferredWidth:27*stage.u;Layout.preferredHeight:27*stage.u;url:root.art(root.paletteTrack)|| (root.player?root.player.trackArtUrl:"")}
 ColumnLayout{Layout.fillWidth:true;spacing:1
 Ink{Layout.fillWidth:true;text:root.webActive?(root.webPlaylist&&root.webPlaylist.title?root.webPlaylist.title:root.webQueueReady?"Up Next":"Now playing"):root.homeMode?(root.homeSection==="playlists"?"Your playlists":root.homeSection==="recent"?"Recently played":"Suggested tracks"):root.searchMode&&root.hits.length?"Search results":"Continue Playing";font.bold:true;font.pixelSize:11.5*stage.u}
 Ink{Layout.fillWidth:true;text:root.webActive?(root.webQueueReady?root.playbackLabel+" · "+(root.webPlaylist?(root.webPlaylist.kind==="album"?"Album":root.webPlaylist.kind==="mix"?"Mix":"Playlist"):"Live queue")+(root.webPlaylist&&root.webPlaylist.owner?" · "+root.webPlaylist.owner:"")+(root.webPlaylist&&root.webPlaylist.trackCount?" · "+root.webPlaylist.trackCount+" tracks":""):root.playbackLabel):root.homeMode?root.label(root.sourceName):root.searchMode&&root.hits.length?root.label(root.sourceName):"Your listening queue";font.pixelSize:9.5*stage.u;color:"#baffffff"}
 }
 Tool{Layout.preferredWidth:22*stage.u;Layout.preferredHeight:26*stage.u;glyph:root.player&&root.player.isPlaying?"pause":"play";hint:"Play / Pause";enabled:!!root.player&&root.player.canTogglePlaying;onClicked:root.playPause()}
 Tool{Layout.preferredWidth:22*stage.u;Layout.preferredHeight:26*stage.u;text:"↻";hint:root.webActive?"Refresh YouTube Music queue":root.homeMode?"Refresh library":"Refresh Sonora queue";enabled:root.webActive||root.engineReady;onClicked:{if(root.webActive){root.webQueue=({});if(!webQueueRead.running&&root.player){webQueueRead.command=[root.queueBridge,"read",root.player.trackTitle];webQueueRead.running=true}}else if(root.homeMode){root.homeRetries=0;root.loadHome()}else if(!qp.running)qp.running=true}}
 }
 RowLayout{visible:root.homeMode&&!root.webActive;Layout.fillWidth:true;spacing:2*stage.u
 Repeater{model:[{k:"suggested",t:"Suggested"},{k:"playlists",t:"Playlists"},{k:"recent",t:"Recent"}]
 delegate:Tool{required property var modelData;Layout.fillWidth:true;Layout.preferredWidth:1;Layout.minimumWidth:0;Layout.preferredHeight:24*stage.u;text:modelData.t;textTone:root.homeSection===modelData.k?root.edgeColor:"#c3ffffff";onClicked:root.chooseHomeSection(modelData.k)}}
 }
 ListView{id:list;Layout.fillWidth:true;Layout.fillHeight:true;clip:true;spacing:3*stage.u;model:root.tracks
 keyNavigationEnabled:false
 boundsBehavior:Flickable.StopAtBounds
 flickDeceleration:1800
 ScrollBar.vertical:ScrollBar{policy:ScrollBar.AsNeeded;width:4;interactive:true}
 currentIndex:root.tracks.length?root.selected:-1
 Connections{target:root;function onSelectedChanged(){Qt.callLater(()=>{if(root.tracks.length)list.positionViewAtIndex(root.selected,ListView.Contain)})}}
 delegate:Rectangle{required property var modelData;required property int index
 id:railRow
 property bool current:root.isCurrent(modelData)
 property bool focused:index===root.selected
 width:list.width;height:(current?52:36)*stage.u;radius:9*stage.u;clip:true
 color:current?Qt.rgba(.18,.17,.20,.86):area.containsMouse?"#a544505d":focused?"#883b4856":"#552d3641"
 border.width:current?1.2:focused?.7:.5
 border.color:current?root.accentAlpha(.68):focused?"#42ffffff":"#17ffffff"
 opacity:current||focused?1:Math.max(.25,Math.min(1,(list.height-(y-list.contentY))/Math.max(1,58*stage.u)))
 Rectangle{anchors.fill:parent;anchors.margins:1;radius:railRow.radius-1;visible:railRow.current
 gradient:Gradient{GradientStop{position:0;color:"#60ffffff"} GradientStop{position:.48;color:"#18ffffff"} GradientStop{position:1;color:root.accentAlpha(.26)}}}
 Rectangle{visible:railRow.current;anchors.left:parent.left;anchors.right:parent.right;anchors.top:parent.top;anchors.margins:3*stage.u;height:1;color:"#70ffffff"}
 Rectangle{visible:railRow.current;anchors.left:parent.left;anchors.right:parent.right;anchors.bottom:parent.bottom;anchors.margins:2*stage.u;height:1;opacity:root.glowActive?.45+root.glowLevel*.55:.55
 gradient:Gradient{orientation:Gradient.Horizontal;GradientStop{position:0;color:root.accentAlpha(0)} GradientStop{position:.5;color:root.edgeColor} GradientStop{position:1;color:root.accentAlpha(0)}}}
 RowLayout{anchors.fill:parent;anchors.leftMargin:7*stage.u;anchors.rightMargin:8*stage.u;anchors.topMargin:3*stage.u;anchors.bottomMargin:3*stage.u;spacing:8*stage.u
 AlbumArt{Layout.preferredWidth:(railRow.current?35:27)*stage.u;Layout.preferredHeight:(railRow.current?35:27)*stage.u;radius:5*stage.u;url:root.art(modelData);fallback:root.fallbackArt(modelData)}
 ColumnLayout{Layout.fillWidth:true;spacing:1*stage.u
 Ink{Layout.fillWidth:true;text:modelData.title||"Unknown";font.weight:railRow.current?Font.DemiBold:Font.Medium;font.pixelSize:11.5*stage.u;color:railRow.current?Qt.lighter(root.edgeColor,1.4):"#f5f2f0";style:Text.Outline;styleColor:"#58000000"}
 Ink{Layout.fillWidth:true;text:root.trackSubtitle(modelData);font.pixelSize:9.5*stage.u;color:"#bcffffff";style:Text.Outline;styleColor:"#44000000"}
 }
 Row{visible:railRow.current&&!!root.player&&root.player.isPlaying;spacing:2*stage.u;Layout.preferredWidth:15*stage.u;Layout.preferredHeight:13*stage.u
 Repeater{model:3;delegate:Rectangle{required property int index;width:2.5*stage.u;radius:1.25*stage.u;color:root.edgeColor;anchors.verticalCenter:parent.verticalCenter;height:(3+Math.min(10,root.glowLevel*11*(1-index*.13)))*stage.u;Behavior on height{NumberAnimation{duration:90}}}}
 }
 }
 MouseArea{id:area;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor;onClicked:{root.selected=index;root.pick(modelData);keyTarget.forceActiveFocus()}}
 }}
 Ink{Layout.fillWidth:true;visible:!root.tracks.length;text:root.webActive?"Start playback in "+root.playbackLabel:root.homeMode?(homeProbe.running?"Loading library…":root.homeError|| (root.homeSection==="suggested"?"No queued suggestions yet":root.homeSection==="playlists"?"No playable saved playlists":"No recent queue tracks")):root.engineAvailable?"Search to find your music":"Start a media player";font.pixelSize:12*stage.u;color:"#d9ffffff"}
 }
 }
 Item{id:flow;clip:true;width:620*stage.u;height:270*stage.u;transformOrigin:Item.TopLeft;scale:stage.widgetScale("flow",width,height);x:stage.wx("flow",width,scale);y:stage.wy("flow",height,scale)
 EdgeGlow{anchors.fill:parent;cornerRadius:18*stage.u;active:root.lights("flow");level:root.glowLevel*root.edgeStrength;colorTone:root.edgeColor}
 property real cardSpacing:(root.coverFlowEnabled?102:206)*stage.u
 property real dragTravel:0
 property real dragOffset:drag.active?Math.max(-300*stage.u,Math.min(300*stage.u,dragTravel)):0
 DragHandler{
   id:drag
   target:null
   enabled:root.tracks.length>1
   xAxis.enabled:true
   yAxis.enabled:false
   onActiveTranslationChanged:if(active)flow.dragTravel=activeTranslation.x
   onActiveChanged:{
     if(active){flow.dragTravel=activeTranslation.x;keyTarget.forceActiveFocus()}
     else{const n=root.gestureSteps(flow.dragTravel,flow.cardSpacing);flow.dragTravel=0;if(n)root.step(n)}
   }
 }

 Repeater{id:coverRepeater;model:root.tracks.length
 delegate:Rectangle{id:card;required property int index
 property int delta:((index-root.selected+root.tracks.length+Math.floor(root.tracks.length/2))%Math.max(1,root.tracks.length))-Math.floor(root.tracks.length/2)
 property int actual:index
 opacity:Math.abs(delta)<=2?(root.coverFlowEnabled?(delta===0?1:Math.abs(delta)===1?.96:.86):1):0
 visible:opacity>0
 Behavior on opacity{NumberAnimation{duration:180}}
 property var track:root.tracks[actual]
 property bool artworkReady:cardArt.ready
 width:196*stage.u;height:249*stage.u
 x:flow.width/2-width/2+delta*flow.cardSpacing+flow.dragOffset
 y:flow.height/2-height/2+(root.coverFlowEnabled?Math.abs(delta)*8*stage.u:0);z:10-Math.abs(delta);scale:(root.coverFlowEnabled?1-Math.min(2,Math.abs(delta))*.095:1)+(cardHover.hovered&&!drag.active&&delta===0?.025:0)
 radius:10*stage.u;color:"#b2443f40";border.width:1.3;border.color:cardHover.hovered?"#edffffff":delta===0?root.accentAlpha(.8):"#65ffffff";gradient:Gradient{GradientStop{position:0;color:"#bd79736f"} GradientStop{position:1;color:card.delta===0?Qt.tint("#e12e292b",root.accentAlpha(.12)):"#c3322c2f"}}
 transform:Rotation{origin.x:card.width/2;origin.y:card.height/2;axis{x:0;y:1;z:0}angle:!root.coverFlowEnabled||card.delta===0?0:(card.delta<0?38:-38);Behavior on angle{NumberAnimation{duration:320;easing.type:Easing.OutCubic}}}
 Behavior on x{enabled:!drag.active;NumberAnimation{duration:320;easing.type:Easing.OutCubic}}
 Behavior on y{NumberAnimation{duration:250;easing.type:Easing.OutCubic}}
 Behavior on scale{NumberAnimation{duration:320;easing.type:Easing.OutCubic}}
 AlbumArt{id:cardArt;x:6*stage.u;y:6*stage.u;width:parent.width-12*stage.u;height:width;url:Math.abs(card.delta)<=3?root.art(card.track):"";fallback:Math.abs(card.delta)<=3?root.fallbackArt(card.track):""}
 Ink{anchors.left:parent.left;anchors.right:parent.right;anchors.bottom:parent.bottom;anchors.bottomMargin:24*stage.u;anchors.leftMargin:9;anchors.rightMargin:9;text:card.track?(card.track.album||card.track.title):"";font.bold:true;font.pixelSize:13*stage.u;horizontalAlignment:Text.AlignHCenter}
 Ink{anchors.bottom:parent.bottom;anchors.bottomMargin:8*stage.u;anchors.left:parent.left;anchors.right:parent.right;text:root.artist(card.track);font.pixelSize:11*stage.u;color:"#d5ffffff";horizontalAlignment:Text.AlignHCenter}
 HoverHandler{id:cardHover;cursorShape:drag.active?Qt.ClosedHandCursor:Qt.PointingHandCursor}
 TapHandler{gesturePolicy:TapHandler.DragThreshold;onTapped:{if(root.selected===card.actual)root.pick(card.track);else root.selected=card.actual;keyTarget.forceActiveFocus()}}
 }}
 Column{anchors.centerIn:parent;spacing:9;visible:!root.tracks.length
 Ink{anchors.horizontalCenter:parent.horizontalCenter;text:"Your music, in focus.";font.pixelSize:28*stage.u;font.weight:Font.Light}
 Ink{anchors.horizontalCenter:parent.horizontalCenter;text:root.webActive?"Start music in "+root.playbackLabel:root.homeMode?"Choose another library tab or search":root.engineAvailable?"Search "+root.label(root.sourceName)+" to get started":"Automatic detects compatible media players";font.pixelSize:13*stage.u;color:"#d1ffffff"}
 }
 WheelHandler{
 property real accumulated:0
 property double lastWheel:0
 onWheel:e=>{
   const now=Date.now()
   if(now-lastWheel>350)accumulated=0
   lastWheel=now
   const px=e.pixelDelta
   const angle=e.angleDelta
   const pixel=px&&(px.x!==0||px.y!==0)
   const vec=pixel?px:angle
   const delta=Math.abs(vec.x)>Math.abs(vec.y)?vec.x:vec.y
   if(!delta)return
   const amount=pixel?delta*3:delta
   if(accumulated*amount<0)accumulated=0
   accumulated+=amount
   const steps=Math.trunc(accumulated/120)
   if(steps!==0){root.step(-Math.max(-3,Math.min(3,steps)));accumulated%=120;keyTarget.forceActiveFocus()}
   e.accepted=true
 }
 }
 }
 Column{id:bars;width:568*stage.u;transformOrigin:Item.TopLeft;scale:stage.widgetScale("bars",width,height);x:stage.wx("bars",width,scale);y:stage.wy("bars",height,scale);spacing:7*stage.u
 Glass{width:parent.width;height:31*stage.u;radius:height/2;color:"#8b181619"
 RowLayout{id:searchRow;anchors.left:parent.left;anchors.right:parent.right;anchors.leftMargin:12*stage.u;anchors.rightMargin:8*stage.u;anchors.verticalCenter:parent.verticalCenter;anchors.verticalCenterOffset:-1*stage.u;height:26*stage.u;spacing:8*stage.u;layoutDirection:Qt.LeftToRight
 Item{Layout.alignment:Qt.AlignVCenter;Layout.preferredWidth:16*stage.u;Layout.preferredHeight:16*stage.u
 Canvas{anchors.centerIn:parent;width:16*stage.u;height:16*stage.u
 onPaint:{let c=getContext("2d");c.reset();c.scale(width/24,height/24);c.strokeStyle="#d9ffffff";c.lineWidth=1.8;c.lineCap="round";c.beginPath();c.arc(10,10,6,0,Math.PI*2);c.stroke();c.beginPath();c.moveTo(14.5,14.5);c.lineTo(20,20);c.stroke()}
 }}
 TextField{id:query;Layout.fillWidth:true;Layout.alignment:Qt.AlignVCenter;Layout.preferredHeight:26*stage.u;Layout.minimumHeight:26*stage.u;Layout.maximumHeight:26*stage.u;padding:0;verticalAlignment:TextInput.AlignVCenter;topPadding:0;bottomPadding:0;enabled:root.engineReady&&!root.webActive;placeholderText:root.webActive?"Browse in "+root.playbackLabel:root.startingSonora?"Starting Sonora...":root.engineReady?"Search "+root.label(root.sourceName):root.engineAvailable?"Start Sonora from Music sources":"Play music in any compatible app";placeholderTextColor:"#d9ffffff";color:"#fff";font.pixelSize:12*stage.u;background:null;selectByMouse:true;onAccepted:if(text.trim()){root.run(["search","--type","song","--limit","15","--",text.trim()]);keyTarget.forceActiveFocus()}}
 Tool{text:"↵";Layout.alignment:Qt.AlignVCenter;Layout.preferredWidth:26*stage.u;Layout.preferredHeight:26*stage.u;Layout.minimumHeight:26*stage.u;Layout.maximumHeight:26*stage.u;padding:0;hint:"Search · Enter";enabled:root.engineReady&&!root.webActive&&!cmd.running&&query.text.trim()!=="";onClicked:{root.run(["search","--type","song","--limit","15","--",query.text.trim()]);keyTarget.forceActiveFocus()}}
 }}
 Glass{id:playerBar;width:parent.width;height:44*stage.u;radius:height/2
 EdgeGlow{anchors.fill:parent;cornerRadius:playerBar.radius;active:root.lights("player");level:root.glowLevel*root.edgeStrength;colorTone:root.edgeColor}
 RowLayout{anchors.fill:parent;anchors.leftMargin:7*stage.u;anchors.rightMargin:7*stage.u;anchors.topMargin:4*stage.u;anchors.bottomMargin:4*stage.u;spacing:1
 Tool{iconSource:root.brandIcon(root.webActive?root.playbackLabel:root.sourceName,root.webActive&&root.player?root.player.desktopEntry:"");hint:"Playback source · "+root.playbackLabel;onClicked:root.sourceMenu=!root.sourceMenu}
 Tool{glyph:"shuffle";enabled:root.shuffleAvailable&&!root.nativeTransportBusy;transportActive:root.shuffleActive;hint:root.nativeTransportBusy?"Updating Sonora…":!enabled?"Shuffle unavailable for this player":root.shuffleActive?"Shuffle on · click to turn off":"Shuffle off · click to turn on";Accessible.name:hint;onClicked:root.toggleShuffle()}
 Tool{glyph:"prev";enabled:!!root.player&&root.player.canGoPrevious;onClicked:root.previousTrack()}
 Tool{glyph:root.player&&root.player.isPlaying?"pause":"play";enabled:!!root.player&&root.player.canTogglePlaying;onClicked:root.playPause()}
 Tool{glyph:"next";enabled:!!root.player&&root.player.canGoNext;onClicked:root.nextTrack()}
 Tool{glyph:root.repeatState==="one"?"repeat-one":"repeat";enabled:root.repeatState!=="unavailable"&&!root.nativeTransportBusy;transportActive:root.repeatState!=="unavailable"&&root.repeatState!=="off";hint:root.nativeTransportBusy?"Updating Sonora…":!enabled?"Repeat unavailable for this player":root.repeatState==="one"?"Repeat one · click to turn off":root.repeatState==="all"?"Repeat all · click for repeat one":"Repeat off · click for repeat all";Accessible.name:hint;onClicked:root.cycleRepeat()}
 AlbumArt{Layout.preferredWidth:32*stage.u;Layout.preferredHeight:32*stage.u;url:root.player?root.player.trackArtUrl:""}
 ColumnLayout{Layout.fillWidth:true;Layout.preferredHeight:32*stage.u;spacing:0
 Ink{Layout.fillWidth:true;text:root.player&&root.player.trackTitle?root.player.trackTitle:"Nothing playing";font.bold:true;font.pixelSize:11*stage.u}
 Ink{Layout.fillWidth:true;text:root.player&&root.player.trackArtist?root.player.trackArtist:root.playbackLabel;font.pixelSize:9*stage.u;color:"#d9ffffff"}
 Slider{id:seek;Layout.fillWidth:true;Layout.preferredHeight:6;topPadding:0;bottomPadding:0;leftPadding:0;rightPadding:0;from:0;to:root.player?Math.max(1,root.player.length):1;value:root.player?root.player.position:0;enabled:!!root.player&&root.player.canSeek&&root.player.positionSupported;onMoved:if(root.player)root.player.position=value
 background:Rectangle{x:seek.leftPadding;y:seek.height/2-1;width:seek.availableWidth;height:2;color:"#55ffffff";Rectangle{width:seek.visualPosition*parent.width;height:2;color:root.edgeColor}}
 handle:Rectangle{width:5;height:5;opacity:seek.hovered||seek.pressed?1:0;radius:3;x:seek.leftPadding+seek.visualPosition*(seek.availableWidth-width);y:seek.height/2-height/2;color:"#eee"}
 }}
 Tool{Layout.preferredWidth:24*stage.u;Layout.minimumWidth:20*stage.u;visible:!root.webActive;iconSource:Qt.resolvedUrl(root.favoriteKnown&&root.currentState.liked?"assets/icons/heart-filled.svg":"assets/icons/heart.svg");opacity:root.favoriteKnown?1:.4;enabled:root.favoriteKnown&&!root.favoritePending&&!cmd.running&&!currentProbe.running;hint:root.favoritePending?"Saving favorite…":root.favoriteKnown?(root.currentState.liked?"Remove from favorites":"Add to favorites"):"Favorite unavailable";onClicked:root.toggleFavorite()}
 Tool{glyph:"more";onClicked:root.sourceMenu=!root.sourceMenu}
 Tool{glyph:"lyrics";enabled:root.engineReady&&!root.webActive;onClicked:root.lyricsOn=!root.lyricsOn}
 Tool{glyph:"queue";enabled:root.engineReady&&!root.webActive;hint:root.homeMode?"Back to playing queue":"Browse music library";onClicked:{if(root.homeMode){root.homeMode=false;root.searchMode=false;root.selected=0}else root.browseSource()}}
 Tool{glyph:"volume";enabled:!!root.player&&root.player.volumeSupported;onClicked:root.volumeOn=!root.volumeOn}
 }}
 Ink{anchors.horizontalCenter:parent.horizontalCenter;text:root.playbackLabel+" · "+(root.playbackMode==="auto"?"Auto":"Manual");font.pixelSize:10*stage.u;color:"#d9ffffff"}
 Ink{anchors.horizontalCenter:parent.horizontalCenter;text:root.message;visible:!!root.message && root.message!=="Choose a source or search" && root.message!=="Done";color:"#d9ffffff";font.pixelSize:11*stage.u}
 }
 Rectangle{
 id:sourcePanel
 visible:root.sourceMenu
 property real u:stage.u
 property real above:bars.y+playerBar.y*bars.scale-10*u
 property real below:stage.height-bars.y-bars.height*bars.scale-10*u
 width:Math.min(284*u,stage.width-16*u)
 height:Math.min(440*u,Math.max(80*u,Math.max(above,below)),menuHead.height+sourceCol.implicitHeight+22*u)
 x:Math.max(8*u,Math.min(stage.width-width-8*u,bars.x))
 y:above>=height?above-height:Math.max(8*u,Math.min(stage.height-height-8*u,bars.y+bars.height*bars.scale+8*u))
 z:25;radius:16*u;clip:true
 color:"#fa191d25";border.width:1;border.color:"#38556574"
 gradient:Gradient{GradientStop{position:0;color:"#fa242b35"} GradientStop{position:1;color:"#fc151922"}}
 // Consume background clicks so the popup does not dismiss itself.
 MouseArea{anchors.fill:parent;onClicked:mouse=>mouse.accepted=true}
 Item{id:menuHead;anchors.left:parent.left;anchors.right:parent.right;anchors.top:parent.top;anchors.margins:10*sourcePanel.u;height:65*sourcePanel.u
 RowLayout{anchors.left:parent.left;anchors.right:parent.right;anchors.top:parent.top;height:25*sourcePanel.u;spacing:6*sourcePanel.u
 Ink{Layout.fillWidth:true;text:"Music & appearance";font.pixelSize:14*sourcePanel.u;font.weight:Font.DemiBold}
 Tool{text:"×";Layout.preferredWidth:24*sourcePanel.u;Layout.preferredHeight:24*sourcePanel.u;hint:"Close";onClicked:root.sourceMenu=false}
 }
 Rectangle{anchors.left:parent.left;anchors.right:parent.right;anchors.bottom:parent.bottom;height:29*sourcePanel.u;radius:8*sourcePanel.u;color:"#20101822"
 RowLayout{anchors.fill:parent;anchors.margins:2*sourcePanel.u;spacing:2*sourcePanel.u
 Repeater{model:[{name:"Sources",appearance:false},{name:"Appearance",appearance:true}]
 delegate:Rectangle{required property var modelData
 Layout.fillWidth:true;Layout.fillHeight:true;radius:6*sourcePanel.u;color:root.sourceSettings===modelData.appearance?"#354250":tabHover.containsMouse?"#26303a":"transparent"
 Ink{anchors.centerIn:parent;text:modelData.name;font.pixelSize:11*sourcePanel.u;font.weight:root.sourceSettings===modelData.appearance?Font.DemiBold:Font.Normal;color:root.sourceSettings===modelData.appearance?"#ffffff":"#bac4d0"}
 MouseArea{id:tabHover;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor;onClicked:{root.sourceSettings=modelData.appearance;menuScroll.contentY=0}}
 }}}
 }}
 Flickable{id:menuScroll;anchors.top:menuHead.bottom;anchors.topMargin:5*sourcePanel.u;anchors.left:parent.left;anchors.right:parent.right;anchors.bottom:parent.bottom;anchors.leftMargin:10*sourcePanel.u;anchors.rightMargin:10*sourcePanel.u;anchors.bottomMargin:8*sourcePanel.u
 contentWidth:width;contentHeight:sourceCol.implicitHeight;clip:true;boundsBehavior:Flickable.StopAtBounds
 ScrollBar.vertical:ScrollBar{policy:ScrollBar.AsNeeded;width:3*sourcePanel.u}
 ColumnLayout{id:sourceCol;width:menuScroll.width;spacing:5*sourcePanel.u
 // Sources tab
 ColumnLayout{visible:!root.sourceSettings;Layout.fillWidth:true;spacing:4*sourcePanel.u
 Ink{Layout.fillWidth:true;text:"PLAYBACK TARGET";font.pixelSize:9*sourcePanel.u;font.weight:Font.DemiBold;color:"#a3b0bf";topPadding:4*sourcePanel.u;bottomPadding:2*sourcePanel.u}
 Repeater{model:root.playbackTargets
 delegate:Rectangle{required property var modelData
 property bool chosen:root.playbackMode===modelData.mode
 Layout.fillWidth:true;Layout.preferredHeight:34*sourcePanel.u;radius:7*sourcePanel.u
 color:chosen?"#354350":targetHover.containsMouse?"#29323d":"#222a34"
 border.width:chosen?1:0;border.color:root.accentAlpha(.8)
 RowLayout{anchors.fill:parent;anchors.margins:5*sourcePanel.u;spacing:7*sourcePanel.u
 Rectangle{Layout.preferredWidth:22*sourcePanel.u;Layout.preferredHeight:22*sourcePanel.u;radius:6*sourcePanel.u;color:"#151b24"
 BrandMark{anchors.centerIn:parent;width:17*sourcePanel.u;height:17*sourcePanel.u;name:modelData.title;desktopEntry:modelData.desktopEntry||""}}
 Ink{Layout.fillWidth:true;text:modelData.title;font.weight:Font.DemiBold;font.pixelSize:11*sourcePanel.u}
 Ink{text:modelData.available?modelData.detail:"Offline";font.pixelSize:9*sourcePanel.u;color:"#b2becc";Layout.maximumWidth:78*sourcePanel.u}
 Ink{text:chosen?"✓":"";font.pixelSize:11*sourcePanel.u;color:"#b8d8ff";Layout.preferredWidth:12*sourcePanel.u}
 }
 MouseArea{id:targetHover;anchors.fill:parent;enabled:modelData.available;hoverEnabled:true;cursorShape:Qt.PointingHandCursor;onClicked:{root.selectPlayback(modelData.mode);if(modelData.mode==="sonora")Qt.callLater(root.browseSource)}}
 }}
 Ink{Layout.fillWidth:true;visible:root.providers.length>0;text:"MUSIC SERVICES";font.pixelSize:9*sourcePanel.u;font.weight:Font.DemiBold;color:"#a3b0bf";topPadding:6*sourcePanel.u;bottomPadding:2*sourcePanel.u}
 GridLayout{Layout.fillWidth:true;columns:2;columnSpacing:5*sourcePanel.u;rowSpacing:4*sourcePanel.u
 Repeater{model:root.providers
 delegate:Rectangle{required property var modelData
 property bool chosen:!!modelData.current
 Layout.fillWidth:true;Layout.preferredWidth:120*sourcePanel.u;Layout.minimumWidth:0;Layout.preferredHeight:42*sourcePanel.u;radius:7*sourcePanel.u
 color:chosen?"#354350":providerHover.containsMouse?"#2e3844":"#222a34"
 border.width:chosen?1:0;border.color:root.accentAlpha(.8)
 RowLayout{anchors.fill:parent;anchors.margins:5*sourcePanel.u;spacing:5*sourcePanel.u
 Rectangle{Layout.preferredWidth:21*sourcePanel.u;Layout.preferredHeight:21*sourcePanel.u;radius:6*sourcePanel.u;color:"#151b24"
 BrandMark{anchors.centerIn:parent;width:17*sourcePanel.u;height:17*sourcePanel.u;name:modelData.slug}}
 ColumnLayout{Layout.fillWidth:true;Layout.minimumWidth:0;spacing:1
 Ink{Layout.fillWidth:true;text:root.label(modelData.slug);font.pixelSize:10*sourcePanel.u;font.weight:Font.DemiBold}
 Ink{Layout.fillWidth:true;text:modelData.current?"Active":modelData.stored?"Connected":"Connect";font.pixelSize:9*sourcePanel.u;color:modelData.current?"#acd2ff":"#a7b2bf"}
 }
 }
 MouseArea{id:providerHover;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor;onClicked:{root.selectPlayback("sonora");if(modelData.stored){if(modelData.current)Qt.callLater(root.browseSource);else root.run(["provider",modelData.slug])}else{root.shown=false;Quickshell.execDetached([root.engine])}}}
 }}}
 Rectangle{Layout.fillWidth:true;Layout.preferredHeight:1;color:"#33434e5e"}
 RowLayout{Layout.fillWidth:true;spacing:3*sourcePanel.u
 Tool{Layout.fillWidth:true;Layout.preferredHeight:28*sourcePanel.u;visible:root.engineAvailable;text:root.startingSonora?"Starting…":root.engineReady?"Open Sonora":"Start Sonora";enabled:!root.startingSonora;onClicked:{if(root.engineReady){root.shown=false;Quickshell.execDetached([root.engine])}else root.startSonora()}}
 Tool{Layout.fillWidth:true;Layout.preferredHeight:28*sourcePanel.u;visible:root.webActive&&!!root.player&&root.player.canRaise;text:"Open player";onClicked:{root.player.raise();root.shown=false}}
 Tool{Layout.fillWidth:true;Layout.preferredHeight:28*sourcePanel.u;text:"Appearance ›";onClicked:{root.sourceSettings=true;menuScroll.contentY=0}}
 }
 }
 // Appearance tab
 ColumnLayout{visible:root.sourceSettings;Layout.fillWidth:true;spacing:5*sourcePanel.u
 Ink{Layout.fillWidth:true;text:"DESKTOP LIGHTING";font.pixelSize:9*sourcePanel.u;font.weight:Font.DemiBold;color:"#a3b0bf";topPadding:4*sourcePanel.u}
 RowLayout{Layout.fillWidth:true
 Ink{Layout.fillWidth:true;text:"Audio reactive";font.pixelSize:11*sourcePanel.u}
 GlassToggle{u:sourcePanel.u;checked:root.edgeEnabled;onToggled:root.setLighting(checked,root.edgeStrength,root.edgeScope)}
 }
 RowLayout{visible:root.edgeEnabled;Layout.fillWidth:true
 Ink{text:"Style";font.pixelSize:11*sourcePanel.u;Layout.preferredWidth:47*sourcePanel.u}
 CyclePicker{Layout.fillWidth:true;Layout.preferredHeight:30*sourcePanel.u;u:sourcePanel.u;visible:root.edgeScope==="screen";values:root.lightingStyles;labels:["Beat Orbit","Spectrum Bars","Spectral Aurora","Corner Bloom"];current:root.edgeStyle;onChosen:value=>root.setEdgeStyle(value)}
 Ink{visible:root.edgeScope!=="screen";text:"Widget glow";font.pixelSize:11*sourcePanel.u;color:"#a3b0bf"}
 }
 RowLayout{visible:root.edgeEnabled;Layout.fillWidth:true
 Ink{text:"Scope";font.pixelSize:11*sourcePanel.u;Layout.preferredWidth:47*sourcePanel.u}
 CyclePicker{Layout.fillWidth:true;Layout.preferredHeight:30*sourcePanel.u;u:sourcePanel.u;values:["screen","rail","flow","player","all"];labels:["Screen edges","Sidebar","Cover flow","Player","All widgets"];current:root.edgeScope;onChosen:value=>root.setLighting(true,root.edgeStrength,value)}
 }
 RowLayout{visible:root.edgeEnabled;Layout.fillWidth:true
 Ink{text:"Strength";font.pixelSize:11*sourcePanel.u;Layout.preferredWidth:47*sourcePanel.u}
 Slider{id:strengthSlider;Layout.fillWidth:true;Layout.preferredHeight:24*sourcePanel.u;from:.15;to:1;stepSize:.05;value:root.edgeStrength;onMoved:{root.edgeStrength=value;root.saveLighting()}
 background:Rectangle{x:strengthSlider.leftPadding;y:strengthSlider.height/2-height/2;width:strengthSlider.availableWidth;height:4*sourcePanel.u;radius:height/2;color:"#3b4653"
 Rectangle{width:strengthSlider.visualPosition*parent.width;height:parent.height;radius:height/2;color:root.edgeColor}}
 handle:Rectangle{x:strengthSlider.leftPadding+strengthSlider.visualPosition*(strengthSlider.availableWidth-width);y:strengthSlider.height/2-height/2;width:12*sourcePanel.u;height:width;radius:width/2;color:"#f6f7fa";border.width:1;border.color:root.edgeColor}
 }
 Ink{text:Math.round(root.edgeStrength*100)+"%";font.pixelSize:10*sourcePanel.u}
 }
 Ink{visible:root.edgeEnabled;Layout.fillWidth:true;font.pixelSize:9*sourcePanel.u;color:root.audioFailed?"#ffad95":"#a3b0bf";text:root.audioFailed?"Audio monitor unavailable":root.glowActive?"Live speaker audio":"Waiting for playback"}
 Rectangle{Layout.fillWidth:true;Layout.preferredHeight:1;color:"#33434e5e"}
 Ink{Layout.fillWidth:true;text:"WIDGETS & PLAYER";font.pixelSize:9*sourcePanel.u;font.weight:Font.DemiBold;color:"#a3b0bf";topPadding:2*sourcePanel.u}
 RowLayout{Layout.fillWidth:true
 Ink{Layout.fillWidth:true;text:"3D CoverFlow";font.pixelSize:11*sourcePanel.u}
 GlassToggle{u:sourcePanel.u;checked:root.coverFlowEnabled;onToggled:root.setCoverFlow(checked)}
 }
 Ink{Layout.fillWidth:true;text:root.coverFlowEnabled?"Perspective cards":"Flat album cards";font.pixelSize:9*sourcePanel.u;color:"#a3b0bf"}
 RowLayout{Layout.fillWidth:true
 Ink{Layout.fillWidth:true;text:"Immersive mode";font.pixelSize:11*sourcePanel.u}
 GlassToggle{u:sourcePanel.u;checked:root.immersiveEnabled;onToggled:root.setImmersive(checked)}
 }
 RowLayout{Layout.fillWidth:true
 Ink{Layout.fillWidth:true;text:"Mini player";font.pixelSize:11*sourcePanel.u}
 GlassToggle{u:sourcePanel.u;checked:root.miniPlayerEnabled;onToggled:root.setMiniPlayer(checked)}
 }
 RowLayout{Layout.fillWidth:true;spacing:4*sourcePanel.u
 Ink{text:"Accent";font.pixelSize:11*sourcePanel.u;Layout.preferredWidth:47*sourcePanel.u}
 Repeater{model:[{m:"album",t:"Auto",c:root.albumAccent},{m:"blue",t:"Blue",c:"#65a8ff"},{m:"warm",t:"Warm",c:"#ffae69"}]
 delegate:Rectangle{required property var modelData;Layout.fillWidth:true;Layout.preferredHeight:25*sourcePanel.u;radius:6*sourcePanel.u;color:root.accentMode===modelData.m?"#354350":"#222a34";border.color:root.accentMode===modelData.m?modelData.c:"#33434e5e";border.width:1
 Row{anchors.centerIn:parent;spacing:4*sourcePanel.u;Rectangle{width:7*sourcePanel.u;height:7*sourcePanel.u;radius:4*sourcePanel.u;color:modelData.c;anchors.verticalCenter:parent.verticalCenter} Ink{text:modelData.t;font.pixelSize:9*sourcePanel.u}}
 MouseArea{anchors.fill:parent;cursorShape:Qt.PointingHandCursor;onClicked:root.accentMode=modelData.m}
 }}}
 RowLayout{Layout.fillWidth:true
 Ink{Layout.fillWidth:true;text:"Sidebar perspective";font.pixelSize:11*sourcePanel.u}
 GlassToggle{u:sourcePanel.u;checked:root.railPerspective;onToggled:root.railPerspective=checked}
 }
 RowLayout{visible:root.engineAvailable;Layout.fillWidth:true
 Ink{Layout.fillWidth:true;text:"Auto-start Sonora";font.pixelSize:11*sourcePanel.u}
 GlassToggle{u:sourcePanel.u;checked:layoutPrefs.autoStartSonora;onToggled:{layoutPrefs.autoStartSonora=checked;layoutPrefs.setValue("autoStartSonora",checked);layoutPrefs.sync();if(checked){root.autoLaunchAttempted=false;root.refreshEngine()}}}
 }
 Tool{Layout.fillWidth:true;Layout.preferredHeight:28*sourcePanel.u;text:"Customize widgets  ›";onClicked:root.startEdit()}
 }
 }}
 }
 Glass{visible:root.volumeOn;x:Math.max(8,bars.x+bars.width*bars.scale-width);y:bars.y>=height+16?bars.y-height-8:Math.min(stage.height-height-8,bars.y+bars.height*bars.scale+4);width:170*stage.u;height:48*stage.u;z:26;color:"#bd292529"
 Slider{anchors.fill:parent;anchors.margins:8;from:0;to:1;value:root.player?root.player.volume:0;enabled:!!root.player&&root.player.volumeSupported;onMoved:if(root.player&&root.player.volumeSupported)root.player.volume=value}}
 Item{
 anchors.fill:parent;z:100;visible:root.editLayout
 MouseArea{anchors.fill:parent;onClicked:{}}
 Repeater{model:[{n:"clock",t:"Clock"},{n:"rail",t:"Music rail"},{n:"flow",t:"Cover Flow"},{n:"bars",t:"Player + search"}]
 delegate:WidgetEditFrame{required property var modelData;canvas:stage;widget:stage.itemFor(modelData.n);label:modelData.t;moveTo:(x,y)=>stage.moveWidget(modelData.n,x,y);resizeTo:k=>stage.resizeWidget(modelData.n,k)}
 }
 Glass{anchors.top:parent.top;anchors.topMargin:30;anchors.horizontalCenter:parent.horizontalCenter;width:Math.min(560,parent.width-24);height:55;radius:16;color:"#ed232832";z:10
 RowLayout{anchors.fill:parent;anchors.margins:8;spacing:6
 ColumnLayout{Layout.fillWidth:true;spacing:2
 Ink{text:"Customize widgets";font.bold:true;font.pixelSize:14}
 Ink{text:"Drag to move • corner to resize";font.pixelSize:11;color:"#caffffff"}}
 Tool{text:"Reset";Layout.preferredWidth:58;onClicked:root.resetWidgets()}
 Tool{text:"Cancel";Layout.preferredWidth:60;onClicked:root.finishEdit(false)}
 Tool{text:"Done";Layout.preferredWidth:60;onClicked:root.finishEdit(true)}
 }}
 }
 Item{visible:!root.webActive&&root.lyricsOn;x:stage.width*.74;y:stage.height*.15;width:stage.width*.23;height:stage.height*.45
 Column{anchors.centerIn:parent;width:parent.width;spacing:14*stage.u
 Ink{width:parent.width;wrapMode:Text.WordWrap;elide:Text.ElideNone;text:root.lyric.current?root.lyric.current.text:root.lyric.lines&&root.lyric.lines.length?root.lyric.lines[0].text:"Lyrics unavailable";font.pixelSize:28*stage.u;font.bold:true}
 Ink{width:parent.width;wrapMode:Text.WordWrap;elide:Text.ElideNone;text:root.lyric.next?root.lyric.next.text:"";font.pixelSize:21*stage.u;color:"#80ffffff"}
 }}
 }
 }
}
