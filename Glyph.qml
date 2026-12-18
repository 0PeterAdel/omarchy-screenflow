import QtQuick
Canvas {
 id:icon
 property string glyph:""
 property color ink:"#fff"
 onGlyphChanged:requestPaint()
 onInkChanged:requestPaint()
 onPaint:{
 let c=getContext("2d");c.reset();c.scale(width/24,height/24);c.strokeStyle=ink;c.fillStyle=ink;c.lineWidth=1.65;c.lineCap="round";c.lineJoin="round"
 function line(a){c.beginPath();c.moveTo(a[0],a[1]);for(let i=2;i<a.length;i+=2)c.lineTo(a[i],a[i+1]);c.stroke()}
 function poly(a){c.beginPath();c.moveTo(a[0],a[1]);for(let i=2;i<a.length;i+=2)c.lineTo(a[i],a[i+1]);c.closePath();c.fill()}
 function dot(x,y,r){c.beginPath();c.arc(x,y,r,0,Math.PI*2);c.fill()}
 if(glyph==="prev"){poly([17,5,7,12,17,19]);c.fillRect(4,5,2,14)}
 else if(glyph==="next"){poly([7,5,17,12,7,19]);c.fillRect(18,5,2,14)}
 else if(glyph==="play")poly([8,5,19,12,8,19])
 else if(glyph==="pause"){c.fillRect(7,5,3,14);c.fillRect(14,5,3,14)}
 else if(glyph==="youtube"){c.fillStyle="#ff174c";dot(12,12,10);c.strokeStyle="#fff";c.beginPath();c.arc(12,12,6,0,Math.PI*2);c.stroke();c.fillStyle="#fff";poly([10,8,15,12,10,16])}
 else if(glyph==="spotify"){c.fillStyle="#1ed760";dot(12,12,11);c.strokeStyle="#14251b";c.lineWidth=1.8;for(let i=0;i<3;i++){c.beginPath();c.moveTo(5+i,8+i*3.6);c.quadraticCurveTo(12,5+i*3.8,19-i,10+i*3.5);c.stroke()}}
 else if(glyph==="soundcloud"){for(let i=0;i<6;i++)c.fillRect(2+i*1.6,12-Math.min(i,3)*1.3,1,6+Math.min(i,3)*1.3);dot(14,12,5);dot(19,14,4);c.fillRect(10,12,10,6)}
 else if(glyph==="amazon"){poly([8,5,18,10,8,15]);c.beginPath();c.moveTo(4,17);c.quadraticCurveTo(12,22,20,17);c.stroke()}
 else if(glyph==="tidal"){for(let p of [[6,6],[12,6],[18,6],[12,12],[12,18]])poly([p[0],p[1]-3,p[0]+3,p[1],p[0],p[1]+3,p[0]-3,p[1]])}
 else if(glyph==="deezer"){for(let i=0;i<5;i++)c.fillRect(3+i*4,18-[7,12,15,10,13][i],2.5,[7,12,15,10,13][i])}
 else if(glyph==="shuffle"){line([3,6,7,6,17,18,21,18]);line([17,14,21,18,17,22]);line([3,18,7,18,10,14]);line([13,10,17,6,21,6]);line([17,2,21,6,17,10])}
 else if(glyph==="repeat"||glyph==="repeat-one"){line([4,10,4,6,19,6,19,9]);line([16,3,19,6,22,3]);line([20,14,20,18,5,18,5,15]);line([2,21,5,18,8,21]);if(glyph==="repeat-one"){line([10,11,12,9,12,15]);line([10,15,14,15])}}
 else if(glyph==="lyrics"){line([4,5,20,5,20,17,10,17,6,21,6,17,4,17,4,5]);line([8,9,16,9]);line([8,13,14,13])}
 else if(glyph==="more"){dot(5,12,1.4);dot(12,12,1.4);dot(19,12,1.4)}
 else if(glyph==="close"){line([6,6,18,18]);line([18,6,6,18])}
 else if(glyph==="volume"){poly([3,9,7,9,12,5,12,19,7,15,3,15]);line([16,8,18,10,18,14,16,16]);line([19,5,22,9,22,15,19,19])}
 else if(glyph==="music"){line([9,17,9,5,19,3,19,15]);dot(6,18,3);dot(16,16,3)}
 else if(glyph==="queue"){line([7,6,21,6]);line([7,12,21,12]);line([7,18,21,18]);dot(3,6,1);dot(3,12,1);dot(3,18,1)}
 }
}
