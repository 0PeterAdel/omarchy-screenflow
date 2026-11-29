import QtQuick
import Quickshell.Io
Rectangle {
 id:a
 property string url:""
 property string fallback:""
 property string cached:""
 property string requested:""
 readonly property bool ready:coverImage.status===Image.Ready
 property bool supported:!url.startsWith("file:") && !url.startsWith("/") && (/^https:\/\/([^/]+\.)?(googleusercontent\.com|ytimg\.com|ggpht\.com|scdn\.co|mzstatic\.com)\//i.test(url)||!!fallback)
 radius:8;color:"#342e32";clip:true
 function fetch(){
  if(proc.running||!visible||!supported)return
  requested=url+"|"+fallback
  proc.command=["/usr/bin/python3",decodeURIComponent(Qt.resolvedUrl("artwork_cache.py").toString().replace(/^file:\/\//,"")),url,fallback]
  proc.running=true
 }
 onUrlChanged:{cached="";Qt.callLater(fetch)}
 onFallbackChanged:{cached="";Qt.callLater(fetch)}
 onVisibleChanged:if(visible)Qt.callLater(fetch)
 Component.onCompleted:Qt.callLater(fetch)
 Process{
 id:proc
 stdout:StdioCollector{id:result}
 onExited:(code,status)=>{if(a.requested===a.url+"|"+a.fallback){a.cached=code===0?result.text.trim():""}else Qt.callLater(a.fetch)}
 }
 Timer{interval:25000;running:a.visible&&a.supported&&!a.cached;repeat:true;onTriggered:a.fetch()}
 Image{id:coverImage;anchors.fill:parent;source:a.supported?a.cached:a.url;fillMode:Image.PreserveAspectCrop;asynchronous:true}
 Text{anchors.centerIn:parent;visible:coverImage.status!==Image.Ready;text:"♪";font.pixelSize:parent.width*.26;color:"#80ffffff"}
}
