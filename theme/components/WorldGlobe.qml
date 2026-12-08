import QtQuick
import QtQuick.Window
import "WorldLand.js" as WorldLand

Item {
    id: root
    objectName: "worldGlobe"
    property real scaleF: 1.0
    property color accentColor: "#FF9900"
    property string fontFamily: "monospace"
    property bool animationsRunning: true
    property real rotationAngle: 0.45
    width: 396 * scaleF
    height: 470 * scaleF

    Timer {
        interval: 100; repeat: true
        running: root.visible && root.animationsRunning
        onTriggered: { root.rotationAngle = (root.rotationAngle + 0.005) % (Math.PI * 2); surface.requestPaint() }
    }
    Text {
        x: 24 * root.scaleF
        text: "GLOBAL OBSERVATION // EARTH"
        color: root.accentColor
        font.family: root.fontFamily
        font.pixelSize: 12 * root.scaleF
        font.letterSpacing: 1 * root.scaleF
        renderType: Text.NativeRendering
    }
    Rectangle { x: 24 * root.scaleF; y: 25 * root.scaleF; width: root.width - 48 * root.scaleF; height: 1; color: root.accentColor; opacity: 0.4 }
    Canvas {
        id: surface
        property real pixelRatio: Screen.devicePixelRatio
        y: 34 * root.scaleF
        width: root.width * pixelRatio
        height: width
        scale: 1 / pixelRatio
        transformOrigin: Item.TopLeft
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            var c = getContext("2d"); c.reset(); c.scale(pixelRatio, pixelRatio)
            var size = root.width, cx = size/2, cy = size/2, radius = size * 0.425
            var sine = Math.sin(root.rotationAngle), cosine = Math.cos(root.rotationAngle)
            var tilt = Math.PI / 12, st = Math.sin(tilt), ct = Math.cos(tilt)
            function project(vector) {
                var x = vector[0] * cosine + vector[2] * sine
                var z = vector[2] * cosine - vector[0] * sine
                return { x: cx + radius * x, y: cy - radius * (vector[1] * ct - z * st), z: vector[1] * st + z * ct }
            }
            function coordinate(lat, lon) {
                return project([Math.cos(lat)*Math.sin(lon), Math.sin(lat), Math.cos(lat)*Math.cos(lon)])
            }
            function segmentPath(points) {
                var drawing = false, previous = null
                c.beginPath()
                for (var i = 0; i < points.length; i++) {
                    var p = points[i]
                    if (previous && (p.z >= 0) !== (previous.z >= 0)) {
                        var t = previous.z / (previous.z - p.z)
                        var ix = previous.x + (p.x-previous.x) * t
                        var iy = previous.y + (p.y-previous.y) * t
                        if (p.z >= 0) { c.moveTo(ix, iy); drawing = true }
                        else { c.lineTo(ix, iy); drawing = false }
                    }
                    if (p.z >= 0) {
                        if (!drawing) c.moveTo(p.x, p.y); else c.lineTo(p.x, p.y)
                        drawing = true
                    } else drawing = false
                    previous = p
                }
            }
            var gradient = c.createRadialGradient(cx-radius*.4, cy-radius*.5, 0, cx, cy, radius)
            gradient.addColorStop(0, "#000000"); gradient.addColorStop(1, "#000000")
            c.fillStyle = gradient
            c.beginPath(); c.arc(cx, cy, radius, 0, Math.PI*2); c.fill()
            c.save()
            c.beginPath(); c.arc(cx, cy, radius, 0, Math.PI*2); c.clip()
            c.strokeStyle = "#663300"
            c.lineWidth = Math.max(0.7, root.scaleF * 0.7)
            for (var lat = -60; lat <= 60; lat += 30) {
                var parallel = []
                for (var lon = -180; lon <= 180; lon += 4) parallel.push(coordinate(lat*Math.PI/180, lon*Math.PI/180))
                segmentPath(parallel); c.stroke()
            }
            for (var meridian = 0; meridian < 360; meridian += 30) {
                var points = []
                for (var latitude = -90; latitude <= 90; latitude += 4) points.push(coordinate(latitude*Math.PI/180, meridian*Math.PI/180))
                segmentPath(points); c.stroke()
            }
            c.strokeStyle = root.accentColor
            c.lineWidth = Math.max(0.85, root.scaleF * 1.1)
            for (var ring = 0; ring < WorldLand.coastlines.length; ring++) {
                var land = WorldLand.coastlines[ring], projected = [], allFront = true
                for (var vertex = 0; vertex < land.length; vertex++) {
                    var point = project(land[vertex]); projected.push(point)
                    if (point.z < 0) allFront = false
                }
                segmentPath(projected)
                if (allFront) { c.closePath(); c.fillStyle = "#331900"; c.fill() }
                c.stroke()
            }
            c.restore()
            c.strokeStyle = root.accentColor; c.lineWidth = Math.max(1, root.scaleF)
            c.beginPath(); c.arc(cx, cy, radius, 0, Math.PI*2); c.stroke()
            c.globalAlpha = 0.3
            c.beginPath(); c.arc(cx, cy, radius + 7*root.scaleF, 0, Math.PI*2); c.stroke()
            c.globalAlpha = 0.85
            for (var mark = 0; mark < 4; mark++) {
                var angle = mark*Math.PI/2
                c.beginPath()
                c.moveTo(cx+(radius+10*root.scaleF)*Math.cos(angle),cy+(radius+10*root.scaleF)*Math.sin(angle))
                c.lineTo(cx+(radius+16*root.scaleF)*Math.cos(angle),cy+(radius+16*root.scaleF)*Math.sin(angle))
                c.stroke()
            }
        }
    }
    Text {
        y: root.width + 39 * root.scaleF
        width: parent.width
        text: "PLANETARY GRID · ONLINE"
        horizontalAlignment: Text.AlignHCenter
        color: root.accentColor
        font.family: root.fontFamily
        font.pixelSize: 12 * root.scaleF
        font.letterSpacing: 1 * root.scaleF
        renderType: Text.NativeRendering
    }
    Text {
        y: root.width + 62 * root.scaleF
        width: parent.width
        text: "VIEW CENTER  15° N / " + Math.abs(Math.round(((360 - root.rotationAngle*180/Math.PI + 180)%360)-180)) + "° " + ((((360-root.rotationAngle*180/Math.PI+180)%360)-180) < 0 ? "W" : "E")
        horizontalAlignment: Text.AlignHCenter
        color: "#CC7700"
        font.family: root.fontFamily
        font.pixelSize: 10 * root.scaleF
        renderType: Text.NativeRendering
    }
}
