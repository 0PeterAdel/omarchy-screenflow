import QtQuick
Item {
 id:edge
 property bool active:false
 property real level:0
 property color colorTone:"#55aaff"
 opacity:active?Math.min(.85,.14+level*.78):0
 visible:opacity>.005
 Behavior on opacity{NumberAnimation{duration:110}}
 property real depth:Math.max(12,Math.min(width,height)*.019)
 property color bright:Qt.rgba(colorTone.r,colorTone.g,colorTone.b,.78)
 property color mid:Qt.rgba(colorTone.r,colorTone.g,colorTone.b,.22)
 property color clear:Qt.rgba(colorTone.r,colorTone.g,colorTone.b,0)
 Rectangle{anchors.top:parent.top;anchors.left:parent.left;anchors.right:parent.right;height:edge.depth;gradient:Gradient{GradientStop{position:0;color:edge.bright} GradientStop{position:.24;color:edge.mid} GradientStop{position:1;color:edge.clear}}}
 Rectangle{anchors.bottom:parent.bottom;anchors.left:parent.left;anchors.right:parent.right;height:edge.depth;gradient:Gradient{GradientStop{position:0;color:edge.clear} GradientStop{position:.76;color:edge.mid} GradientStop{position:1;color:edge.bright}}}
 Rectangle{anchors.left:parent.left;anchors.top:parent.top;anchors.bottom:parent.bottom;width:edge.depth;gradient:Gradient{orientation:Gradient.Horizontal;GradientStop{position:0;color:edge.bright} GradientStop{position:.24;color:edge.mid} GradientStop{position:1;color:edge.clear}}}
 Rectangle{anchors.right:parent.right;anchors.top:parent.top;anchors.bottom:parent.bottom;width:edge.depth;gradient:Gradient{orientation:Gradient.Horizontal;GradientStop{position:0;color:edge.clear} GradientStop{position:.76;color:edge.mid} GradientStop{position:1;color:edge.bright}}}
}
