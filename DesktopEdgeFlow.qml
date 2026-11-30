import QtQuick

// Scene-graph gradients: no Canvas texture, no shader compilation, no
// full-screen flashing. Each ribbon is a softly tapered moving segment.
Item {
    id: glow
    property bool active: false
    property real level: 0
    property real strength: .75
    property color colorTone: "#65a8ff"
    property real phase: 0
    property real energy: Math.sqrt(Math.max(0, Math.min(1, level)))
    property color luminous: Qt.lighter(Qt.tint(colorTone, "#55b9ddff"), 1.35)
    Behavior on energy { NumberAnimation { duration: 380; easing.type: Easing.OutCubic } }
    opacity: active ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 240 } }
    clip: true

    NumberAnimation on phase {
        from: 0; to: 1
        duration: 14000
        loops: Animation.Infinite
        running: glow.active
    }

    Repeater {
        model: 4
        delegate: Item {
            id: ribbon
            required property int index
            property bool horizontal: index % 2 === 0
            property real span: horizontal ? glow.width : glow.height
            property real travel: .5 + .31 * Math.sin(2 * Math.PI * (glow.phase + index * .23))
            property real length: span * (.26 + .23 * glow.energy)
            property real depth: Math.min(44, Math.max(18, Math.min(glow.width, glow.height) * (.022 + .025 * glow.energy)))
            property real intensity: glow.strength * (.48 + .48 * glow.energy)
            width: length
            height: depth
            x: index === 0 ? span * travel - length / 2
               : index === 1 ? glow.width
               : index === 2 ? span * travel + length / 2 : 0
            y: index === 0 ? 0
               : index === 1 ? span * travel - length / 2
               : index === 2 ? glow.height : span * travel + length / 2
            rotation: index * 90
            transformOrigin: Item.TopLeft

            // Nested gradient bands approximate a smooth light falloff
            // in the inward direction without painting transparent pixels.
            Repeater {
                model: 18
                delegate: Rectangle {
                    required property int index
                    property real a: ribbon.intensity * .72 * Math.pow(1 - index / 18, 2.8)
                    x: 0
                    y: index * ribbon.depth / 18
                    width: ribbon.width
                    height: ribbon.depth / 18 + .4
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: "transparent" }
                        GradientStop { position: .18; color: Qt.rgba(glow.luminous.r,glow.luminous.g,glow.luminous.b,a*.30) }
                        GradientStop { position: .5; color: Qt.rgba(glow.luminous.r,glow.luminous.g,glow.luminous.b,a) }
                        GradientStop { position: .82; color: Qt.rgba(glow.luminous.r,glow.luminous.g,glow.luminous.b,a*.30) }
                        GradientStop { position: 1; color: "transparent" }
                    }
                }
            }
            Rectangle {
                width: ribbon.width
                height: 2 + 2 * glow.energy
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "transparent" }
                    GradientStop { position: .25; color: Qt.rgba(glow.luminous.r,glow.luminous.g,glow.luminous.b,ribbon.intensity*.55) }
                    GradientStop { position: .5; color: Qt.rgba(glow.luminous.r,glow.luminous.g,glow.luminous.b,Math.min(1,ribbon.intensity*1.35)) }
                    GradientStop { position: .75; color: Qt.rgba(glow.luminous.r,glow.luminous.g,glow.luminous.b,ribbon.intensity*.55) }
                    GradientStop { position: 1; color: "transparent" }
                }
            }
        }
    }
}
