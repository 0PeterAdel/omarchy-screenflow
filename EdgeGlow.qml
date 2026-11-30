import QtQuick
Item {
 id:edge
 property bool active:false
 property real level:0
 property color colorTone:"#55aaff"
 opacity:active?Math.min(.95,Math.max(0,level)*1.35):0
 visible:opacity>.005
 Behavior on opacity{NumberAnimation{duration:edge.active?100:180;easing.type:Easing.OutCubic}}
 property real depth:Math.min(Math.min(width,height)*.32,Math.max(7,Math.min(width,height)*(.014+.021*level)))
 property color bright:Qt.rgba(colorTone.r,colorTone.g,colorTone.b,.78)
 property color mid:Qt.rgba(colorTone.r,colorTone.g,colorTone.b,.22)
 property color clear:Qt.rgba(colorTone.r,colorTone.g,colorTone.b,0)
 Rectangle{anchors.top:parent.top;anchors.left:parent.left;anchors.right:parent.right;height:edge.depth;gradient:Gradient{GradientStop{position:0;color:edge.bright} GradientStop{position:.24;color:edge.mid} GradientStop{position:1;color:edge.clear}}}
 Rectangle{anchors.bottom:parent.bottom;anchors.left:parent.left;anchors.right:parent.right;height:edge.depth;gradient:Gradient{GradientStop{position:0;color:edge.clear} GradientStop{position:.76;color:edge.mid} GradientStop{position:1;color:edge.bright}}}
 Rectangle{anchors.left:parent.left;anchors.top:parent.top;anchors.bottom:parent.bottom;width:edge.depth;gradient:Gradient{orientation:Gradient.Horizontal;GradientStop{position:0;color:edge.bright} GradientStop{position:.24;color:edge.mid} GradientStop{position:1;color:edge.clear}}}
 Rectangle{anchors.right:parent.right;anchors.top:parent.top;anchors.bottom:parent.bottom;width:edge.depth;gradient:Gradient{orientation:Gradient.Horizontal;GradientStop{position:0;color:edge.clear} GradientStop{position:.76;color:edge.mid} GradientStop{position:1;color:edge.bright}}}
}
