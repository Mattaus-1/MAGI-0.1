import QtQuick

Item {
    id: emblem
    Canvas {
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            ctx.scale(width / 600, height / 550)
            ctx.strokeStyle = "#ff0000"
            ctx.lineWidth = 6
            ctx.beginPath()
            ctx.moveTo(20, 35); ctx.lineTo(2, 3); ctx.lineTo(598, 3); ctx.lineTo(580, 35)
            ctx.moveTo(244, 450); ctx.lineTo(300, 548); ctx.lineTo(356, 450)
            ctx.stroke()
            ctx.lineWidth = 3
            function eye(x, y) {
                ctx.beginPath()
                ctx.moveTo(x - 67, y)
                ctx.quadraticCurveTo(x, y - 42, x + 67, y)
                ctx.quadraticCurveTo(x, y + 42, x - 67, y)
                ctx.stroke()
                ctx.beginPath(); ctx.arc(x, y, 14, 0, Math.PI * 2); ctx.stroke()
            }
            eye(90, 50); eye(103, 103); eye(130, 163)
            eye(510, 50); eye(497, 103); eye(470, 163)
        }
    }
    FontLoader { id: mono; source: "../assets/fonts/ShareTechMono-Regular.ttf" }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.055
        text: "S E E L E"
        color: "#ff0000"
        font.family: mono.name
        font.pixelSize: 34 * emblem.width / 600
        font.letterSpacing: 5 * emblem.width / 600
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.175
        text: "G E H E I M B U N D\nD E R\nS E E L E"
        horizontalAlignment: Text.AlignHCenter
        lineHeight: 1.8
        color: "#ff0000"
        font.family: mono.name
        font.pixelSize: 15 * emblem.width / 600
    }
}
