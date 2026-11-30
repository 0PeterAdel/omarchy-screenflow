import QtQuick

// Four localized, slowly travelling light ribbons. Only the small brush
// textures are painted; motion uses scene-graph transforms.
Item {
    id: glow
    property bool active: false
    property real level: 0
    property real strength: .75
    property color colorTone: "#65a8ff"
    property real phase: 0
    property real energy: Math.max(0, Math.min(1, Math.sqrt(Math.max(0, level))))
    Behavior on energy { NumberAnimation { duration: 360; easing.type: Easing.OutCubic } }

    clip: true
    opacity: active ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 300 } }
    NumberAnimation on phase {
        from: 0
        to: 1
        duration: 18000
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
            property real travel: .5 + .36 * Math.sin(2 * Math.PI * (glow.phase + index * .23))
            property real length: span * (.23 + .18 * glow.energy)
            property real depth: Math.min(54, Math.max(12, Math.min(glow.width, glow.height) * (.018 + .027 * glow.energy)))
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
            opacity: glow.strength * Math.min(.85, (.12 + .62 * glow.energy) * (.78 + .22 * Math.sin(2 * Math.PI * (glow.phase + index * .17))))

            Canvas {
                id: brush
                width: 256
                height: 64
                property color tone: glow.colorTone
                onToneChanged: requestPaint()
                transform: Scale {
                    xScale: ribbon.width / brush.width
                    yScale: ribbon.height / brush.height
                }
                onPaint: {
                    let ctx = getContext("2d")
                    ctx.reset()
                    ctx.clearRect(0, 0, width, height)
                    const rgb = Math.round(tone.r * 255) + "," + Math.round(tone.g * 255) + "," + Math.round(tone.b * 255)
                    function rgba(a) { return "rgba(" + rgb + "," + a + ")" }
                    function wash(scaleY, alpha) {
                        ctx.save()
                        ctx.scale(1, scaleY)
                        let g = ctx.createRadialGradient(128, 0, 0, 128, 0, 128)
                        g.addColorStop(0, rgba(alpha))
                        g.addColorStop(.28, rgba(alpha * .8))
                        g.addColorStop(.58, rgba(alpha * .22))
                        g.addColorStop(1, rgba(0))
                        ctx.fillStyle = g
                        ctx.fillRect(0, 0, 256, 128)
                        ctx.restore()
                    }
                    wash(.5, .43)
                    wash(.08, .87)
                }
            }
        }
    }
}
