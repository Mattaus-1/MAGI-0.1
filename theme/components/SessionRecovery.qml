import QtQuick
import QtQuick.Window

Rectangle {
    id: root
    width: 1920; height: 1080
    color: "#000000"
    property string fontBase: "../assets/fonts/"
    property bool allowSkip: true
    property string failureText: ""
    property string statusText: "CONECTANDO SERVIÇOS DA SESSÃO"
    property int minimumDuration: 5000
    property real progress: 0
    property real elapsed: 0
    property double started: Date.now()
    property int tick: 0
    property bool completionSent: false
    readonly property real recovery: Math.max(0, Math.min(failureText.length > 0 ? Math.min(progress, .94) : progress, (elapsed - 350) / (minimumDuration - 650)))
    readonly property int percent: Math.floor(recovery * 100)
    readonly property color amber: "#FF9900"
    readonly property color cleanBlue: "#72B5D8"
    readonly property color corruptRed: "#D50910"
    readonly property real sf: Math.min(width / 1280, height / 820)
    signal skipRequested()
    signal recoveryFinished()
    focus: true
    Keys.onEscapePressed: if (allowSkip) skipRequested()
    FontLoader { id: mono; source: root.fontBase + "ShareTechMono-Regular.ttf" }
    FontLoader { id: bold; source: root.fontBase + "SairaCondensed-Bold.ttf" }
    Timer {
        interval: 80; running: root.visible && !root.completionSent; repeat: true
        onTriggered: {
            root.elapsed = Date.now() - root.started
            root.tick++
            diagram.requestPaint()
            if (root.recovery >= 1 && root.failureText.length === 0 && !finishDelay.running) finishDelay.start()
        }
    }
    Timer {
        id: finishDelay; interval: 300
        onTriggered: {
            root.completionSent = true
            root.recoveryFinished()
        }
    }
    Item {
        id: ui
        width: 1180; height: 740
        scale: root.sf
        anchors.centerIn: parent
        transformOrigin: Item.Center
        Rectangle { width: parent.width; height: 1; color: root.amber }
        Text { layer.enabled: true; renderType: Text.NativeRendering; y: 13; text: "NERV // MAGI SYSTEM     複合電算機"; color: root.amber; font.family: mono.name; font.pixelSize: 15; font.letterSpacing: 2 }
        Text { layer.enabled: true; renderType: Text.NativeRendering; anchors.right: parent.right; y: 13; text: "RECOVERY PROTOCOL : 263"; color: root.amber; font.family: mono.name; font.pixelSize: 15 }
        Text { layer.enabled: true; renderType: Text.NativeRendering; x: 8; y: 75; text: "浸食 / CORRUPTION"; color: root.corruptRed; font.family: mono.name; font.pixelSize: 19 }
        Text { layer.enabled: true; renderType: Text.NativeRendering; x: 8; y: 109; text: "FILE : MAGI_SYS\nMODE : RESTORATION\nPRIORITY : AAA"; color: root.amber; font.family: mono.name; font.pixelSize: 14; lineHeight: 1.45 }
        Text { layer.enabled: true; renderType: Text.NativeRendering; anchors.right: parent.right; y: 75; text: root.percent === 100 ? "承認 / APPROVED" : "審議中 / PROCESSING"; color: root.percent === 100 ? root.cleanBlue : root.amber; font.family: mono.name; font.pixelSize: 19 }
        Canvas {
            id: diagram
            // Native output pixels; keep only the diagram on the redraw path.
            property real ratio: Screen.devicePixelRatio * root.sf
            x: 20; y: 125
            width: 1140 * ratio; height: 435 * ratio
            scale: 1 / ratio
            transformOrigin: Item.TopLeft
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                var c = getContext("2d"); c.reset(); c.scale(ratio, ratio)
                var shapes = [
                    [[395,0],[745,0],[745,210],[635,275],[505,275],[395,210]],
                    [[30,190],[285,190],[420,310],[420,425],[30,425]],
                    [[855,190],[1110,190],[1110,425],[720,425],[720,310]]
                ]
                c.strokeStyle = "#FF9900"; c.lineWidth = 3
                c.beginPath(); c.moveTo(570,275); c.lineTo(570,345)
                c.moveTo(420,350); c.lineTo(720,350); c.stroke()
                function outline(points) {
                    c.beginPath(); c.moveTo(points[0][0], points[0][1])
                    for (var i=1; i<points.length; i++) c.lineTo(points[i][0],points[i][1])
                    c.closePath()
                }
                for (var panel=0; panel<3; panel++) {
                    var pts = shapes[panel]
                    c.save(); outline(pts); c.clip()
                    c.fillStyle = "#D50910"; c.fillRect(0,0,1140,435)
                    for (var row=0; row<27; row++) {
                        for (var col=0; col<72; col++) {
                            var seed = (col*31 + row*17 + panel*43) % 97 / 97
                            // Irregular circuit front advances through each MAGI core.
                            var order = ((col / 71) * 0.62 + (row / 26) * 0.23 + seed * 0.15)
                            var cleaned = root.recovery >= 1 || order < root.recovery
                            var infection = root.elapsed < 350 && seed > root.elapsed / 350
                            c.fillStyle = cleaned ? "#72B5D8" : (infection ? "#3B080B" : "#D50910")
                            c.fillRect(col*16,row*16,16,16)
                            c.strokeStyle = cleaned ? "#5393B5" : "#96080D"; c.lineWidth = 0.6
                            if ((row+col+panel)%3===0) c.strokeRect(col*16,row*16,32,16)
                            if (!cleaned && (col*7+row*13+root.tick)%41===0) {
                                c.fillStyle = "#130305"; c.fillRect(col*16,row*16,30,5)
                            }
                        }
                    }
                    c.restore(); outline(pts)
                    c.strokeStyle = "#FF9900"; c.lineWidth = 1.5; c.stroke()
                }
            }
        }
        Repeater {
            model: [
                {name:"BALTHASAR·2", x:415, y:215, w:350},
                {name:"CASPER·3", x:50, y:437, w:390},
                {name:"MELCHIOR·1", x:740, y:437, w:390}
            ]
            delegate: Column {
                required property var modelData
                x: modelData.x; y: modelData.y; width: modelData.w
                Text { layer.enabled: true; renderType: Text.NativeRendering; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: modelData.name; color: "#000000"; font.family: bold.name; font.pixelSize: 48 }
                Text { layer.enabled: true; renderType: Text.NativeRendering; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.recovery >= 1 ? "RESTORED / 正常" : "REPAIR IN PROGRESS"; color: "#000000"; font.family: mono.name; font.pixelSize: 14 }
            }
        }
        Rectangle { x: 455; y: 426; width: 270; height: 58; color: "#000000" }
        Text { layer.enabled: true; renderType: Text.NativeRendering; x: 455; y: 423; width: 270; horizontalAlignment: Text.AlignHCenter; text: "MAGI"; color: root.amber; font.family: bold.name; font.pixelSize: 48; font.letterSpacing: 8 }
        Text { layer.enabled: true; renderType: Text.NativeRendering;
            y: 576; width: parent.width
            text: root.elapsed < 350 ? "CONTAMINATION DETECTED" : (root.percent === 100 ? "MAGI CONSENSUS : 3/3 — SYSTEM RESTORED" : "PURGING CORRUPTED BLOCKS / 侵食除去")
            horizontalAlignment: Text.AlignHCenter; color: root.percent === 100 ? root.cleanBlue : root.amber
            font.family: mono.name; font.pixelSize: 20; font.letterSpacing: 2
        }
        Rectangle {
            x: 190; y: 618; width: 800; height: 8; color: "#320A0A"
            Rectangle { height: parent.height; width: parent.width * root.recovery; color: root.cleanBlue }
        }
        Text { layer.enabled: true; renderType: Text.NativeRendering; x: 1010; y: 602; text: ("00" + root.percent).slice(-3) + "%"; color: root.cleanBlue; font.family: bold.name; font.pixelSize: 34 }
        Text { layer.enabled: true; renderType: Text.NativeRendering; y: 649; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.failureText.length > 0 ? root.failureText : root.statusText; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; color: root.amber; font.family: mono.name; font.pixelSize: 15 }
        Rectangle { y: 698; width: parent.width; height: 1; color: "#CC7700" }
        Text { layer.enabled: true; renderType: Text.NativeRendering; y: 714; text: "RED : CONTAMINATED    BLUE : RESTORED"; color: "#CC7700"; font.family: mono.name; font.pixelSize: 12 }
        Text { layer.enabled: true; renderType: Text.NativeRendering; anchors.right: parent.right; y: 714; visible: root.allowSkip; text: "ESC / MOSTRAR DESKTOP"; color: "#CC7700"; font.family: mono.name; font.pixelSize: 12 }
    }
    Canvas {
        anchors.fill: parent; opacity: 0.12
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            var c=getContext("2d"); c.reset(); c.fillStyle="#000000"
            for(var y=1;y<height;y+=4)c.fillRect(0,y,width,1)
        }
    }
}
