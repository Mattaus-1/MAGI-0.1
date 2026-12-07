import QtQuick
import QtQuick.Window

Rectangle {
    id: root
    objectName: "openingSplash"
    anchors.fill: parent
    color: "#000000"
    property real scaleF: 1.0
    property int terminalTick: 0
    property real globeAngle: 0
    signal dismissed()
    Timer {
        interval: 120; repeat: true; running: root.visible && root.opacity > 0
        onTriggered: { root.terminalTick++; artwork.requestPaint() }
    }
    Timer {
        interval: 33; repeat: true; running: root.visible && root.opacity > 0
        onTriggered: { root.globeAngle += 0.015; globe.requestPaint() }
    }
    focus: visible
    Component.onCompleted: Qt.callLater(function() { root.forceActiveFocus() })

    FontLoader {
        id: mono
        source: "../assets/fonts/ShareTechMono-Regular.ttf"
        onStatusChanged: { artwork.requestPaint(); globe.requestPaint() }
    }

    // Cache geometry once per resize; terminal updates only redraw glyphs.
    Canvas {
        id: artwork
        property real unit: Math.min(root.height, root.width * 0.73)
        property real pixelRatio: Screen.devicePixelRatio
        property var glyphs: []
        width: unit * 1.03
        height: unit * 0.86
        x: (root.width - width) / 2
        y: root.height * 0.455 - height / 2
        canvasSize: Qt.size(width * pixelRatio, height * pixelRatio)
        onWidthChanged: { glyphs = []; requestPaint() }
        onHeightChanged: { glyphs = []; requestPaint() }
        function buildGeometry() {
            var points = []
            var fontSize = Math.max(10, unit / 69)
            var stepX = fontSize * 0.66, stepY = fontSize * 1.13
            var radius = unit * 0.112
            var rays = []
            for (var ray = 0; ray < 12; ray++) {
                var angle = ray * Math.PI / 6
                rays.push({ c: Math.cos(angle), s: Math.sin(angle), length: unit * (0.414 + 0.055 * Math.cos(angle * 2)) })
            }
            for (var row = -30; row <= 30; row++) {
                var dy = row * stepY
                for (var col = -65; col <= 65; col++) {
                    var dx = col * stepX
                    if (dx*dx + dy*dy <= Math.pow(radius + stepX * 1.7, 2)) continue
                    for (var i = 0; i < rays.length; i++) {
                        var r = rays[i]
                        var along = dx * r.c + dy * r.s
                        var t = (along - radius * 1.25) / (r.length - radius * 1.25)
                        if (t < 0 || t > 1) continue
                        var across = -dx * r.s + dy * r.c
                        var halfWidth = Math.max(stepX * 0.3, unit * 0.036 * Math.pow(1 - t, 0.8))
                        if (Math.abs(across) > halfWidth) continue
                        var seed = Math.floor(Math.abs(Math.sin((row + 53) * 12.9898 + (col + 91) * 78.233) * 43758.5453))
                        points.push({ x: width/2 + dx, y: height/2 + dy, seed: seed })
                        break
                    }
                }
            }
            glyphs = points
        }
        onPaint: {
            if (mono.status !== FontLoader.Ready || unit <= 0) return
            if (glyphs.length === 0) buildGeometry()
            var c = getContext("2d"); c.reset(); c.scale(pixelRatio, pixelRatio)
            c.font = Math.max(10, unit / 69) + "px '" + mono.name + "'"
            c.textAlign = "center"; c.textBaseline = "middle"
            var alphabet = "0123456789ABCDEF:|/\\+=-."
            for (var i = 0; i < glyphs.length; i++) {
                var p = glyphs[i]
                var glyphSeed = p.seed + Math.floor((root.terminalTick + p.seed % 4) / 4) * 29
                c.fillStyle = p.seed % 6 === 0 ? "#c5cbd2" : "#f3f5f7"
                c.fillText(alphabet[glyphSeed % alphabet.length], p.x, p.y)
            }
        }
        opacity: 0
        NumberAnimation on opacity { from: 0; to: 1; duration: 350; running: root.visible }
    }

    // Only this small canvas updates at 30 fps. The rays update at 8 fps.
    Canvas {
        id: globe
        property real unit: Math.min(root.height, root.width * 0.73)
        property real pixelRatio: Screen.devicePixelRatio
        width: unit * 0.24
        height: width
        x: (root.width - width) / 2
        y: root.height * 0.455 - height / 2
        canvasSize: Qt.size(width * pixelRatio, height * pixelRatio)
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            if (mono.status !== FontLoader.Ready) return
            var c = getContext("2d"); c.reset(); c.scale(pixelRatio, pixelRatio)
            var radius = unit * 0.112
            var cx = width / 2, cy = height / 2
            var tilt = 0.18
            function project(lat, lon) {
                var z = Math.cos(lat) * Math.cos(lon)
                return { x: radius * Math.cos(lat) * Math.sin(lon),
                         y: radius * (Math.sin(lat) * Math.cos(tilt) - z * Math.sin(tilt)),
                         z: Math.sin(lat) * Math.sin(tilt) + z * Math.cos(tilt) }
            }
            c.translate(cx, cy)
            c.fillStyle = "#000000"
            c.beginPath(); c.arc(0, 0, radius + 2, 0, Math.PI * 2); c.fill()
            c.strokeStyle = "#ffffff"; c.lineWidth = Math.max(0.8, unit / 1080)
            c.beginPath(); c.arc(0, 0, radius, 0, Math.PI * 2); c.stroke()
            c.strokeStyle = "#66717e"
            function curve(points) {
                c.beginPath()
                var drawing = false
                for (var k = 0; k < points.length; k++) {
                    var p = points[k]
                    if (p.z < 0) { drawing = false; continue }
                    if (!drawing) c.moveTo(p.x, p.y); else c.lineTo(p.x, p.y)
                    drawing = true
                }
                c.stroke()
            }
            for (var meridian = 0; meridian < 8; meridian++) {
                var path = []
                for (var n = 0; n <= 60; n++)
                    path.push(project(-Math.PI/2 + n * Math.PI/60, meridian * Math.PI/4 + root.globeAngle))
                curve(path)
            }
            for (var latitude = -60; latitude <= 60; latitude += 30) {
                var latitudePath = []
                for (var m = 0; m <= 120; m++)
                    latitudePath.push(project(latitude * Math.PI/180, m * Math.PI/60))
                curve(latitudePath)
            }
            var alphabet = "0123456789ABCDEF:|/+=-"
            var fontSize = Math.max(10, unit / 69)
            c.font = fontSize + "px '" + mono.name + "'"
            c.textAlign = "center"; c.textBaseline = "middle"
            for (var lat = -70; lat <= 70; lat += 10) {
                for (var lon = 0; lon < 360; lon += 12) {
                    var point = project(lat * Math.PI/180, lon * Math.PI/180 + root.globeAngle)
                    if (point.z < 0.08) continue
                    var seed = Math.abs(lat * 137 + lon * 71)
                    var glyph = seed + Math.floor((root.terminalTick + seed % 4) / 4) * 7
                    c.save()
                    c.translate(point.x, point.y)
                    c.scale(0.4 + point.z * 0.6, 1)
                    c.globalAlpha = 0.35 + point.z * 0.65
                    c.fillStyle = "#f3f5f7"
                    c.fillText(alphabet[glyph % alphabet.length], 0, 0)
                    c.restore()
                }
            }
        }
        opacity: artwork.opacity
    }

    Rectangle {
        width: Math.min(root.width * 0.32, root.height * 0.44)
        height: Math.max(1, root.height / 540)
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height * 0.90
        color: "#ff0800"
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height * 0.952
        text: "PRESSIONE QUALQUER TECLA PARA CONTINUAR"
        renderType: Text.NativeRendering
        color: "#cdd0d4"
        font.family: mono.name
        font.pixelSize: Math.max(12, Math.min(root.width / 90, root.height / 70))
        font.letterSpacing: 3
    }
    // Mouse input is absorbed: advancing requires a keyboard key.
    MouseArea { anchors.fill: parent; onClicked: root.forceActiveFocus() }
    Keys.onPressed: function(event) {
        event.accepted = true
        if (!event.isAutoRepeat) root.dismiss()
    }
    function dismiss() {
        if (!visible || dismissAnim.running) return
        dismissAnim.start()
    }
    SequentialAnimation {
        id: dismissAnim
        NumberAnimation { target: root; property: "opacity"; to: 0; duration: 400 }
        ScriptAction { script: { root.visible = false; root.dismissed() } }
    }
}
