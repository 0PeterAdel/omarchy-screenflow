import QtQuick
import QtQuick.Effects

// A reduced-resolution, opt-in backdrop. Never modifies the system wallpaper.
Item {
 id: backdrop
 property string artUrl: ""
 property string fallbackUrl: ""
 property color accent: "#65a8ff"
 readonly property bool artReady: album.ready
 Rectangle {
  anchors.fill: parent
  gradient: Gradient {
   GradientStop { position: 0; color: Qt.tint("#152439", Qt.rgba(backdrop.accent.r, backdrop.accent.g, backdrop.accent.b, .18)) }
   GradientStop { position: 1; color: "#131b28" }
  }
 }
 AlbumArt {
  id: album
  anchors.fill: parent
  radius: 0
  url: backdrop.artUrl
  fallback: backdrop.fallbackUrl
  opacity: ready ? .90 : 0
  Behavior on opacity { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
  layer.enabled: true
  layer.smooth: true
  layer.textureSize: Qt.size(512, Math.max(1, Math.round(512*height/Math.max(1,width))))
  layer.effect: MultiEffect {
   blurEnabled: true
   blur: .85
   blurMax: 48
   saturation: -.10
   autoPaddingEnabled: false
  }
 }
 Rectangle {
  anchors.fill: parent
  gradient: Gradient {
   GradientStop { position: 0; color: "#a4142032" }
   GradientStop { position: .45; color: "#65101d30" }
   GradientStop { position: 1; color: "#ce101a29" }
  }
 }
 Rectangle {
  anchors.fill: parent
  color: Qt.rgba(backdrop.accent.r, backdrop.accent.g, backdrop.accent.b, .09)
 }
}
