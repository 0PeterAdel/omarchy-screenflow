import QtQuick

// Beat-triggered perimeter pulses. No free-running phase or random motion.
// Each onset starts a separate pulse; the interval controls its travel time.
Item {
    id: glow
    property bool active: false
    property real level: 0
    property real strength: .75
    property color colorTone: "#65a8ff"
    property int beatSerial: 0
    property real beatPower: 0
    property real beatInterval: .5
    property real perimeter: 2 * (width + height)
    property color luminous: Qt.lighter(Qt.tint(colorTone, "#55b9ddff"), 1.35)
    clip: true

    Repeater {
        model: 4
        delegate: Item {
            id: pulse
            required property int index
            property real progress: 1
            property real power: 0
            property int travelMs: 1000
            property real head: glow.perimeter * progress
            property real tail: glow.perimeter * (.09 + .045 * power)
            property real intensity: glow.strength * (.48 + .52 * power) * Math.pow(Math.max(0,1-progress),.65)
            anchors.fill: parent
            visible: glow.active && flight.running
            NumberAnimation {
                id: flight
                target: pulse
                property: "progress"
                from: 0; to: 1
                duration: pulse.travelMs
            }
            Connections {
                target: glow
                function onBeatSerialChanged() {
                    if (!glow.active || glow.beatSerial % 4 !== pulse.index) return
                    flight.stop()
                    pulse.power = glow.beatPower
                    pulse.travelMs = Math.round(Math.max(700, Math.min(2100, glow.beatInterval * 2400)))
                    flight.start()
                }
                function onActiveChanged() {
                    if (!glow.active) flight.stop()
                }
            }

            Repeater {
                model: 4
                delegate: Item {
                    id: edge
                    required property int index
                    property bool horizontal: index % 2 === 0
                    property real span: horizontal ? glow.width : glow.height
                    property real start: index === 0 ? 0 : index === 1 ? glow.width : index === 2 ? glow.width+glow.height : 2*glow.width+glow.height
                    property real depth: Math.min(48,Math.max(22,Math.min(glow.width,glow.height)*(.025+.025*pulse.power)))
                    width: span
                    height: depth
                    x: index === 0 || index === 3 ? 0 : glow.width
                    y: index < 2 ? 0 : glow.height
                    rotation: index * 90
                    transformOrigin: Item.TopLeft
                    clip: true

                    Repeater {
                        model: 2
                        delegate: Item {
                            id: segment
                            required property int index
                            x: pulse.head-edge.start-pulse.tail+index*glow.perimeter
                            width: pulse.tail
                            height: edge.depth
                            Repeater {
                                model: 10
                                delegate: Rectangle {
                                    required property int index
                                    property real a: pulse.intensity * .76 * Math.pow(1-index/10,2.5)
                                    y: index*edge.depth/10
                                    width: segment.width
                                    height: edge.depth/10+.4
                                    gradient: Gradient {
                                        orientation: Gradient.Horizontal
                                        GradientStop { position: 0; color: "transparent" }
                                        GradientStop { position: .45; color: Qt.rgba(glow.luminous.r,glow.luminous.g,glow.luminous.b,a*.22) }
                                        GradientStop { position: .82; color: Qt.rgba(glow.luminous.r,glow.luminous.g,glow.luminous.b,a) }
                                        GradientStop { position: 1; color: "transparent" }
                                    }
                                }
                            }
                            Rectangle {
                                width: segment.width
                                height: 3
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0; color: "transparent" }
                                    GradientStop { position: .55; color: Qt.rgba(glow.luminous.r,glow.luminous.g,glow.luminous.b,pulse.intensity*.32) }
                                    GradientStop { position: .82; color: Qt.rgba(glow.luminous.r,glow.luminous.g,glow.luminous.b,Math.min(1,pulse.intensity*1.4)) }
                                    GradientStop { position: 1; color: "transparent" }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
