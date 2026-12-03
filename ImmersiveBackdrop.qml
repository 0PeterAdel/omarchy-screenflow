import QtQuick
import QtQuick.Effects
Item {
 id: backdrop
 property string artwork: ""
 property color accent: "#65a8ff"
 property real pulse: 0
 property int front: -1
 property int loading: -1
 property string requested: ""
 readonly property bool artworkReady: front >= 0
 readonly property string displayedArtwork: front < 0 ? "" : String(slot(front).artwork)
 function slot(index) { return index === 0 ? first : second }
 function refresh() {
   if (artwork === requested) return
   requested = artwork
   if (!artwork) { front = -1; loading = -1; return }
   loading = front === 0 ? 1 : 0
   const target = slot(loading)
   if (target.artwork === artwork && target.ready) accept(loading)
   else target.artwork = artwork
 }
 function accept(index) {
   if (index !== loading || slot(index).artwork !== requested) return
   front = index
   loading = -1
 }
 function failed(index) {
   if (index !== loading || slot(index).artwork !== requested) return
   front = -1
   loading = -1
 }
 onArtworkChanged: Qt.callLater(refresh)
 Component.onCompleted: Qt.callLater(refresh)
 Rectangle { anchors.fill: parent; color: "#10151d" }
 // Use a small render target for the soft background.
 Item {
   width: 480
   height: Math.max(1, backdrop.height * width / Math.max(1, backdrop.width))
   anchors.centerIn: parent
   scale: backdrop.width / width
   ArtLayer { id: first; anchors.fill: parent; layerIndex: 0 }
   ArtLayer { id: second; anchors.fill: parent; layerIndex: 1 }
 }
 component ArtLayer: Item {
   id: artLayer
   required property int layerIndex
   property string artwork: ""
   readonly property bool ready: photo.status === Image.Ready
   z: backdrop.front === layerIndex ? 2 : 1
   opacity: backdrop.front === layerIndex ? 1 : 0
   Behavior on opacity { NumberAnimation { duration: 700; easing.type: Easing.InOutQuad } }
   Image {
     id: photo
     anchors.fill: parent
     visible: false
     source: artLayer.artwork
     sourceSize.width: 480
     sourceSize.height: 480
     fillMode: Image.PreserveAspectCrop
     asynchronous: true
     onStatusChanged: {
       if (status === Image.Ready) backdrop.accept(artLayer.layerIndex)
       else if (status === Image.Error) backdrop.failed(artLayer.layerIndex)
     }
   }
   MultiEffect {
     anchors.fill: parent
     source: photo
     blurEnabled: true
     blur: 1
     blurMax: 48
     autoPaddingEnabled: false
   }
 }
 Rectangle {
   anchors.fill: parent
   color: Qt.rgba(backdrop.accent.r, backdrop.accent.g, backdrop.accent.b, 0.12 + Math.min(1, Math.max(0, backdrop.pulse)) * 0.10)
   Behavior on color { ColorAnimation { duration: 160 } }
 }
 // A low-resolution radial highlight adds depth behind the cards.
 Canvas {
   width: 480
   height: Math.max(1, backdrop.height * width / Math.max(1, backdrop.width))
   anchors.centerIn: parent
   scale: backdrop.width / width
   property color tone: backdrop.accent
   opacity: 0.8 + Math.min(1, Math.max(0, backdrop.pulse)) * 0.2
   onToneChanged: requestPaint()
   onHeightChanged: requestPaint()
   onPaint: {
     const c = getContext("2d")
     const w = width, h = height
     c.clearRect(0, 0, w, h)
     const g = c.createRadialGradient(w * 0.53, h * 0.50, 0, w * 0.53, h * 0.50, w * 0.46)
     g.addColorStop(0, Qt.rgba(tone.r, tone.g, tone.b, 0.50))
     g.addColorStop(0.45, Qt.rgba(tone.r, tone.g, tone.b, 0.19))
     g.addColorStop(1, Qt.rgba(tone.r, tone.g, tone.b, 0))
     c.fillStyle = g
     c.fillRect(0, 0, w, h)
   }
 }
 Rectangle {
   anchors.fill: parent
   gradient: Gradient {
     GradientStop { position: 0; color: "#a80b1018" }
     GradientStop { position: 0.43; color: "#690a1019" }
     GradientStop { position: 1; color: "#ed070b12" }
   }
 }
}
