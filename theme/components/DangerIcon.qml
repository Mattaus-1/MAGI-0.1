import QtQuick
import QtQuick.Window

Item {
    id: icon
    objectName: "dangerIcon"
    layer.enabled: true
    property string label: "DANGER"
    property string fontFamily: "sans-serif"
    property bool solid: false
    property color accent: "#FF6600"
    width: 90
    height: 108

    Canvas {
        id: symbol
        property real pixelRatio: Screen.devicePixelRatio
        width: icon.width * pixelRatio
        height: icon.height * (icon.label.length > 0 ? 0.72 : 1) * pixelRatio
        scale: 1 / pixelRatio
        transformOrigin: Item.TopLeft
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            var c = getContext("2d"); c.reset(); c.scale(pixelRatio, pixelRatio)
            var w = icon.width, h = height / pixelRatio
            c.lineJoin = "round"
            c.lineWidth = Math.max(1.8, w * 0.038)
            c.strokeStyle = icon.accent
            c.fillStyle = icon.solid ? icon.accent : "#000000"
            c.beginPath(); c.moveTo(w * .5, h * .055); c.lineTo(w * .955, h * .91); c.lineTo(w * .045, h * .91); c.closePath(); c.fill(); c.stroke()
            c.fillStyle = icon.solid ? "#000000" : icon.accent
            c.fillRect(w * .467, h * .31, w * .066, h * .31)
            c.beginPath(); c.arc(w * .5, h * .745, w * .037, 0, Math.PI * 2); c.fill()
        }
        Connections { target: icon; function onAccentChanged() { symbol.requestPaint() } function onSolidChanged() { symbol.requestPaint() } }
    }
    Text {
        anchors.bottom: parent.bottom
        width: parent.width
        height: parent.height * 0.28
        visible: icon.label.length > 0
        text: icon.label
        color: icon.accent
        font.family: icon.fontFamily
        font.pixelSize: icon.width * 0.22
        fontSizeMode: Text.Fit
        minimumPixelSize: 8
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        renderType: Text.NativeRendering
    }
}
