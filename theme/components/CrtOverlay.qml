import QtQuick

// Cached monochrome CRT mask; no input handlers and no continuous repaint.
Canvas {
    opacity: 0.16
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onPaint: {
        var c = getContext("2d")
        c.reset()
        c.fillStyle = "#000000"
        for (var y = 1; y < height; y += 4) c.fillRect(0, y, width, 1)
    }
}
