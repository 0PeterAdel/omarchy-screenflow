import QtQuick

// All geometry and luminance are driven by the actual spectral envelopes.
// No autonomous phase, random placement, or flashing full-screen fill.
Item {
    id: fx
    property bool active: false
    property string mode: "spectrum"
    property real strength: .75
    property color tone: "#65a8ff"
    property var bands: []
    property real bass: 0
    property real rms: 0
    property real beatPower: 0
    property int beatSerial: 0
    property real hit: 0
    property real unit: Math.max(.6,Math.min(width/1536,height/960))
    property color vivid: Qt.lighter(Qt.tint(tone,"#44c7ddff"),1.4)
    function band(n) { return Math.max(0,Math.min(1,Number(bands[n])||0)) }
    function shade(n,a) {
        let t=Qt.hsva((Math.max(0,vivid.hsvHue)+n*.18)%1,Math.max(.25,vivid.hsvSaturation),Math.max(.85,vivid.hsvValue),Math.max(0,Math.min(1,a)))
        return t
    }
    clip:true
    onBeatSerialChanged: {
        if(active){hitDecay.stop();hit=beatPower;hitDecay.start()}
    }
    onActiveChanged:if(!active){hitDecay.stop();hit=0}
    NumberAnimation{id:hitDecay;target:fx;property:"hit";to:0;duration:600;easing.type:Easing.OutCubic}

    Repeater {
        model: 4
        delegate: Item {
            id: edge
            required property int index
            property bool horizontal:index%2===0
            property real span:horizontal?fx.width:fx.height
            width:span
            height:64*fx.unit
            x:index===0||index===3?0:fx.width
            y:index<2?0:fx.height
            rotation:index*90
            transformOrigin:Item.TopLeft
            clip:true

            // Mirrored spectrum, shaped as individual light bars.
            Repeater {
                model:fx.mode==="spectrum"?24:0
                delegate:Rectangle {
                    required property int index
                    property int bin:index<12?11-index:index-12
                    property real signal:Math.sqrt(fx.band(bin))
                    x:edge.width*index/24+2*fx.unit
                    y:0
                    width:Math.max(1,edge.width/24-4*fx.unit)
                    height:signal*50*fx.unit
                    radius:Math.min(width/2,3*fx.unit)
                    opacity:fx.active?fx.strength*Math.min(1,signal*1.5):0
                    gradient:Gradient{
                        GradientStop{position:0;color:fx.shade(bin/11,.95)}
                        GradientStop{position:.22;color:fx.shade(bin/11,.65)}
                        GradientStop{position:1;color:"transparent"}
                    }
                    Behavior on height{NumberAnimation{duration:85;easing.type:Easing.OutQuad}}
                    Behavior on opacity{NumberAnimation{duration:120}}
                }
            }

            // Soft, overlapping spectral gradients, inspired by Wavelength.
            Repeater {
                model:fx.mode==="aurora"?12:0
                delegate:Item {
                    id: plume
                    required property int index
                    property real signal:Math.sqrt(fx.band(index))
                    property real amplitude:fx.strength*signal
                    x:edge.width*(index+.5)/12-width/2
                    width:edge.width/6
                    height:(12+42*signal)*fx.unit
                    opacity:fx.active?Math.min(.95,amplitude*1.4):0
                    Behavior on height{NumberAnimation{duration:180}}
                    Behavior on opacity{NumberAnimation{duration:180}}
                    Repeater{
                        model:8
                        delegate:Rectangle{
                            required property int index
                            property real alpha:.9*Math.pow(1-index/8,2.2)
                            y:index*plume.height/8;width:plume.width;height:plume.height/8+.3
                            gradient:Gradient{
                                orientation:Gradient.Horizontal
                                GradientStop{position:0;color:"transparent"}
                                GradientStop{position:.5;color:fx.shade(plume.index/11,alpha)}
                                GradientStop{position:1;color:"transparent"}
                            }
                        }
                    }
                }
            }

            // A kick opens luminous fans at the corners, then decays.
            Repeater {
                model:fx.mode==="corners"?2:0
                delegate:Item{
                    id:fan
                    required property int index
                    property real energy:Math.min(1,fx.hit*.82+Math.sqrt(fx.bass)*.24)
                    width:edge.width*(.12+.25*energy)
                    height:(16+42*energy)*fx.unit
                    x:index===0?0:edge.width-width
                    opacity:fx.active?fx.strength*energy:0
                    Behavior on width{NumberAnimation{duration:100}}
                    Behavior on height{NumberAnimation{duration:100}}
                    Repeater{
                        model:10
                        delegate:Rectangle{
                            required property int index
                            property real alpha:Math.pow(1-index/10,2.2)
                            y:index*fan.height/10;width:fan.width;height:fan.height/10+.3
                            gradient:Gradient{
                                orientation:Gradient.Horizontal
                                GradientStop{position:0;color:fan.index===0?fx.shade(.08,alpha):"transparent"}
                                GradientStop{position:1;color:fan.index===1?fx.shade(.08,alpha):"transparent"}
                            }
                        }
                    }
                }
            }
        }
    }
}
