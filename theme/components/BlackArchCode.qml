import QtQuick
import QtQuick.Window
import "BlackArchMask.js" as BlackArchMask

Item {
    id: root
    objectName: "blackArchCode"
    property real scaleF: 1.0
    property string fontFamily: "monospace"
    property bool animationsRunning: true
    property int codeTick: 0
    width: 396 * scaleF
    height: 470 * scaleF

    Timer {
        interval: 180; repeat: true
        running: root.visible && root.animationsRunning
        onTriggered: { root.codeTick++; codeCanvas.requestPaint() }
    }
    Text {
        x: 24 * root.scaleF
        text: "BLACKARCH // CODE"
        color: "#ff2314"
        font.family: root.fontFamily
        font.pixelSize: 12 * root.scaleF
        font.letterSpacing: 1 * root.scaleF
        renderType: Text.NativeRendering
    }
    Rectangle { x: 24 * root.scaleF; y: 25 * root.scaleF; width: root.width - 48 * root.scaleF; height: 1; color: "#ff2314"; opacity: 0.4 }
    Canvas {
        id: codeCanvas
        property real pixelRatio: Screen.devicePixelRatio
        y: 48 * root.scaleF
        width: root.width * pixelRatio
        height: 370 * root.scaleF * pixelRatio
        scale: 1 / pixelRatio
        transformOrigin: Item.TopLeft
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            var c = getContext("2d"); c.reset(); c.scale(pixelRatio, pixelRatio)
            c.font = (11 * root.scaleF) + "px 'DejaVu Sans Mono'"
            c.textAlign = "center"; c.textBaseline = "middle"
            var alphabet = "01ABCDEF<>/|_"
            var left = (root.width - 360 * root.scaleF) / 2
            for (var row = 0; row < BlackArchMask.rows.length; row++) {
                var line = BlackArchMask.rows[row]
                for (var col = 0; col < line.length; col++) {
                    var kind = line[col]
                    if (kind === " ") continue
                    var seed = row * 137 + col * 71 + row * col * 13
                    var symbol = seed + Math.floor((root.codeTick + seed % 6) / 6) * 7
                    c.fillStyle = kind === "s" ? "#9ba2ad" : (seed % 8 === 0 ? "#bf271b" : "#ff2314")
                    c.fillText(alphabet[symbol % alphabet.length], left + (col+0.5)*6*root.scaleF, (row+0.5)*10*root.scaleF)
                }
            }
        }
    }
    Text {
        y: 435 * root.scaleF
        width: parent.width
        text: "BLACKARCH LINUX · TERMINAL"
        horizontalAlignment: Text.AlignHCenter
        color: "#ff2314"
        font.family: root.fontFamily
        font.pixelSize: 12 * root.scaleF
        font.letterSpacing: 1 * root.scaleF
        renderType: Text.NativeRendering
    }
    Text {
        y: 458 * root.scaleF
        width: parent.width
        text: "HEX STREAM // ACTIVE"
        horizontalAlignment: Text.AlignHCenter
        color: "#9b5149"
        font.family: root.fontFamily
        font.pixelSize: 10 * root.scaleF
        renderType: Text.NativeRendering
    }
}
