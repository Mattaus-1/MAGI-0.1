import QtQuick
import QtQuick.Window
import "InvasionCircuit.js" as Invasion

Rectangle {
    id: root
    width: 1920; height: 1080
    color: "#000000"
    property string fontBase: "../assets/fonts/"
    property bool allowSkip: true
    property string failureText: ""
    property string statusText: "CONECTANDO SERVIÇOS DA SESSÃO"
    property int minimumDuration: 5000
    property int completedHoldDuration: 1300
    property real progress: 0
    property real elapsed: 0
    property double started: Date.now()
    property int tick: 0
    property bool completionSent: false
    readonly property real recovery: Math.max(0, Math.min(failureText.length > 0 ? Math.min(progress, .94) : progress, (elapsed - 350) / (minimumDuration - 650)))
    // Keep the blue preparation meter at 1% while the red infection advances.
    // Actual readiness remains independent and gates completion/desktop exposure.
    readonly property real corruptionDuration: Math.max(400, minimumDuration * .60)
    readonly property real recoveryStart: corruptionDuration + 240
    readonly property bool corruptionStage: elapsed < recoveryStart
    readonly property int balthasarCorruption: Math.min(99, Math.floor(Math.max(0, elapsed) / corruptionDuration * 99))
    readonly property real balthasarPurge: Math.max(0, Math.min(1, (elapsed - recoveryStart - 120) / 600))
    readonly property bool balthasarPurging: !corruptionStage && balthasarPurge < 1
    readonly property bool balthasarRestored: balthasarPurge >= 1
    readonly property int percent: corruptionStage ? 1 : Math.max(1, Math.min(recovery >= 1 && failureText.length === 0 ? 100 : 99, Math.floor(balthasarPurge * 100)))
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
        interval: root.balthasarRestored ? 100 : 33; running: root.visible && !root.completionSent; repeat: true
        onTriggered: {
            root.elapsed = Date.now() - root.started
            root.tick++
            diagram.requestPaint()
            if (root.recovery >= 1 && root.balthasarRestored && root.failureText.length === 0 && !finishDelay.running) finishDelay.start()
        }
    }
    Timer {
        id: finishDelay; interval: root.completedHoldDuration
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
        Text { renderType: Text.QtRendering; y: 13; text: "NERV // MAGI SYSTEM     複合電算機"; color: root.amber; font.family: mono.name; font.pixelSize: 15; font.letterSpacing: 2 }
        Text { renderType: Text.QtRendering; anchors.right: parent.right; y: 13; text: "RECOVERY PROTOCOL : 263"; color: root.amber; font.family: mono.name; font.pixelSize: 15 }
        Text { renderType: Text.QtRendering; x: 8; y: 75; text: root.corruptionStage ? "浸食 / CORRUPTION" : "再構築 / RECONSTRUCTION"; color: root.corruptionStage ? root.corruptRed : root.cleanBlue; font.family: mono.name; font.pixelSize: 19 }
        Text { renderType: Text.QtRendering; x: 8; y: 109; text: "FILE : MAGI_SYS\nMODE : RESTORATION\nPRIORITY : AAA"; color: root.amber; font.family: mono.name; font.pixelSize: 14; lineHeight: 1.45 }
        Text { renderType: Text.QtRendering; anchors.right: parent.right; y: 75; text: root.percent === 100 ? "承認 / APPROVED" : "審議中 / PROCESSING"; color: root.percent === 100 ? root.cleanBlue : root.amber; font.family: mono.name; font.pixelSize: 19 }
        Canvas {
            id: diagram
            property var invasionMaps: Invasion.build(false)
            property var recoveryMaps: Invasion.build(true)
            // Native output pixels; keep only the diagram on the redraw path.
            property real ratio: Math.min(4, Math.ceil(Screen.devicePixelRatio * root.sf * 1.25))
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
                var exit=diagram.recoveryMaps[1][21*72+25]+.045
                var bus=Math.max(0,Math.min(1,(root.balthasarPurge-exit)/.07))
                if(bus>0) {
                    c.strokeStyle="#72B5D8";c.lineWidth=3
                    c.beginPath();c.moveTo(420,350);c.lineTo(420+300*bus,350)
                    if(bus>.45){c.moveTo(570,350);c.lineTo(570,350-75*Math.min(1,(bus-.45)/.55))}
                    c.stroke()
                }
                function outline(points) {
                    c.beginPath(); c.moveTo(points[0][0], points[0][1])
                    for (var i=1; i<points.length; i++) c.lineTo(points[i][0],points[i][1])
                    c.closePath()
                }
                for (var panel=0; panel<3; panel++) {
                    var pts = shapes[panel]
                    c.save(); outline(pts); c.clip()
                    c.fillStyle="#72B5D8";c.fillRect(0,0,1140,435)
                    var minX=1140,maxX=0,minY=435,maxY=0
                    for(var bound=0;bound<pts.length;bound++) {
                        minX=Math.min(minX,pts[bound][0]);maxX=Math.max(maxX,pts[bound][0])
                        minY=Math.min(minY,pts[bound][1]);maxY=Math.max(maxY,pts[bound][1])
                    }
                    // Sparse circuit routing replaces the old graph-paper texture.
                    c.strokeStyle="#34556B";c.lineWidth=1.1;c.globalAlpha=.45
                    for(var bus=0;bus<5;bus++) {
                        var by=minY+32+bus*64
                        var bx=minX+35+((bus*73+panel*41)%170)
                        c.beginPath();c.moveTo(minX,by);c.lineTo(bx,by)
                        c.lineTo(bx,by+23);c.lineTo(bx+76,by+23)
                        c.lineTo(bx+76,by-12);c.lineTo(maxX,by-12);c.stroke()
                    }
                    c.globalAlpha=1
                    var infection=root.balthasarCorruption/99
                    function occupied(col,row) {
                        if(infection>=1)return true
                        if(col<0 || col>=72 || row<0 || row>=28)return false
                        return infection>=diagram.invasionMaps[panel][row*72+col]
                    }
                    var firstRow=Math.floor(minY/16),lastRow=Math.floor(maxY/16)
                    var firstCol=Math.floor(minX/16),lastCol=Math.floor(maxX/16)
                    // Hard black edges and broad blocks echo the invaded MAGI circuits.
                    for(var row=firstRow;row<=lastRow;row++) {
                        for(var col=firstCol;col<=lastCol;col++) {
                            if(!occupied(col,row))continue
                            var x=col*16,y=row*16
                            var seed=((col*31+row*17+panel*43)%97)/97
                            var arrival=diagram.recoveryMaps[panel][row*72+col]
                            // Dissolve each red block only when CASPER's blue wave reaches it.
                            var fragment=root.balthasarPurge>=1?1:Math.max(0,Math.min(1,(root.balthasarPurge-arrival)/.045))
                            if(fragment>=1)continue
                            var shift=fragment*fragment*(25+seed*55)
                            var fx=x+(seed-.5)*shift,fy=y+(row%2?1:-1)*shift
                            c.globalAlpha=1-fragment
                            var voltage=(Math.floor(col/5)+Math.floor(row/4)*3+panel)%5
                            c.fillStyle=voltage===0?"#AF0710":(voltage===3?"#D30A16":"#C30812")
                            c.fillRect(fx,fy,16*(1-fragment)+.3,16*(1-fragment)+.3)
                            if(root.balthasarPurge===0) {
                                c.strokeStyle="#160306";c.lineWidth=3
                                c.beginPath()
                                if(!occupied(col-1,row)){c.moveTo(x,y);c.lineTo(x,y+16)}
                                if(!occupied(col+1,row)){c.moveTo(x+16,y);c.lineTo(x+16,y+16)}
                                if(!occupied(col,row-1)){c.moveTo(x,y);c.lineTo(x+16,y)}
                                if(!occupied(col,row+1)){c.moveTo(x,y+16);c.lineTo(x+16,y+16)}
                                c.stroke()
                            }
                            c.globalAlpha=1
                        }
                    }
                    // Interrupted black data buses sit inside the infected regions.
                    if(root.balthasarPurge<.3) {
                        c.fillStyle="#190407";c.globalAlpha=.8*(1-root.balthasarPurge/.3)
                        for(var trace=0;trace<9;trace++) {
                            var tx=minX+((trace*83+panel*47)%Math.max(32,maxX-minX-64))
                            var ty=minY+((trace*53+panel*31)%Math.max(32,maxY-minY-20))
                            if(occupied(Math.floor(tx/16),Math.floor(ty/16)) && occupied(Math.floor((tx+46)/16),Math.floor(ty/16)))c.fillRect(tx,ty,46,3)
                        }
                        c.globalAlpha=1
                    }
                    if(panel===1) {
                        // The survivor touches the bottom-left corner, in CASPER's final row.
                        c.fillStyle="#72B5D8";c.fillRect(30,409,16,16)
                        c.strokeStyle="#163140";c.lineWidth=1.2;c.strokeRect(30,409,16,16)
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
                Text { renderType: Text.QtRendering; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: modelData.name; color: "#000000"; font.family: bold.name; font.pixelSize: 48 }
                Text { renderType: Text.QtRendering; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.corruptionStage ? "CORRUPTION / 侵食" : (root.balthasarRestored ? "RESTORED / 正常" : "RECONSTRUCTION / 再構築"); color: "#000000"; font.family: mono.name; font.pixelSize: 14 }
            }
        }
        Rectangle { x: 455; y: 426; width: 270; height: 58; color: "#000000" }
        Text { renderType: Text.QtRendering; x: 455; y: 423; width: 270; horizontalAlignment: Text.AlignHCenter; text: "MAGI"; color: root.amber; font.family: bold.name; font.pixelSize: 48; font.letterSpacing: 8 }
        Text { renderType: Text.QtRendering;
            y: 576; width: parent.width
            text: root.corruptionStage ? "MAGI CORRUPTION / 侵食" : (root.balthasarRestored ? (root.percent===100 ? "MAGI CONSENSUS : 3/3 — SYSTEM RESTORED" : "MAGI RESTORED / WAITING FOR SESSION") : "RECONSTRUCTING CORRUPTED BLOCKS / 侵食除去")
            horizontalAlignment: Text.AlignHCenter; color: root.percent === 100 ? root.cleanBlue : root.amber
            font.family: mono.name; font.pixelSize: 20; font.letterSpacing: 2
        }
        Rectangle {
            x: 190; y: 618; width: 800; height: 8; color: "#0A1D2B"
            Rectangle { height: parent.height; width: parent.width * root.percent / 100; color: root.cleanBlue }
        }
        Text { renderType: Text.QtRendering; x: 1010; y: 602; text: ("00" + root.percent).slice(-3) + "%"; color: root.cleanBlue; font.family: bold.name; font.pixelSize: 34 }
        Text { renderType: Text.QtRendering; y: 649; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.failureText.length > 0 ? root.failureText : root.statusText; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; color: root.amber; font.family: mono.name; font.pixelSize: 15 }
        Rectangle { y: 698; width: parent.width; height: 1; color: "#CC7700" }
        Text { renderType: Text.QtRendering; y: 714; text: "RED : CONTAMINATED    BLUE : RESTORED"; color: "#CC7700"; font.family: mono.name; font.pixelSize: 12 }
        Text { renderType: Text.QtRendering; anchors.right: parent.right; y: 714; visible: root.allowSkip; text: "ESC / MOSTRAR DESKTOP"; color: "#CC7700"; font.family: mono.name; font.pixelSize: 12 }
    }
    Canvas {
        anchors.fill: parent; opacity: 0.05
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            var c=getContext("2d"); c.reset(); c.fillStyle="#000000"
            for(var y=1;y<height;y+=4)c.fillRect(0,y,width,1)
        }
    }
}
