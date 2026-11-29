import QtQuick
import QtQuick.Controls
Item {
 id:frame
 required property Item canvas
 required property Item widget
 required property string label
 required property var moveTo
 required property var resizeTo
 property real startX:0
 property real startY:0
 property real startScale:1
 property point startPointer:Qt.point(0,0)
 x:widget.x;y:widget.y;width:widget.width*widget.scale;height:widget.height*widget.scale
 Rectangle{anchors.fill:parent;radius:10;color:"#163ca8ff";border.width:1.5;border.color:"#9cd7ff"}
 MouseArea{
 anchors.fill:parent;cursorShape:pressed?Qt.ClosedHandCursor:Qt.OpenHandCursor
 onPressed:m=>{frame.startPointer=mapToItem(frame.canvas,m.x,m.y);frame.startX=frame.x;frame.startY=frame.y}
 onPositionChanged:m=>{if(pressed){let p=mapToItem(frame.canvas,m.x,m.y);frame.moveTo(frame.startX+p.x-frame.startPointer.x,frame.startY+p.y-frame.startPointer.y)}}
 }
 Rectangle{anchors.left:parent.left;anchors.top:parent.top;anchors.margins:5;width:tag.implicitWidth+16;height:25;radius:8;color:"#e51c2938"
 Text{id:tag;anchors.centerIn:parent;text:frame.label+"  "+Math.round(frame.widget.scale*100)+"%";color:"white";font.pixelSize:11;font.bold:true}}
 Rectangle{
 anchors.right:parent.right;anchors.bottom:parent.bottom;width:24;height:24;radius:7;color:"#ed437ea4";border.color:"#c0eaff"
 Text{anchors.centerIn:parent;text:"↘";color:"white";font.pixelSize:17}
 MouseArea{anchors.fill:parent;cursorShape:Qt.SizeFDiagCursor
 onPressed:m=>{frame.startPointer=mapToItem(frame.canvas,m.x,m.y);frame.startScale=frame.widget.scale}
 onPositionChanged:m=>{if(pressed){let p=mapToItem(frame.canvas,m.x,m.y);let dx=(p.x-frame.startPointer.x)/Math.max(1,frame.widget.width),dy=(p.y-frame.startPointer.y)/Math.max(1,frame.widget.height);frame.resizeTo(frame.startScale+(dx+dy)/2)}}
 }
 }
}
