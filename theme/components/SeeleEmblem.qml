import QtQuick
import QtQuick.Window

Item {
    id: emblem
    objectName: "seeleEmblem"
    property bool animationsRunning: true
    property real gaze: 0
    property int glitchStep: 0
    property int glitchRegion: -1
    property int burstFrame: 0
    property int burstFrames: 0
    property real burstStrength: 0
    property var tearBands: []
    property var burstArea: ({x:0,y:0,w:0,h:0})
    readonly property bool canAnimate: visible && animationsRunning
    onCanAnimateChanged: {
        quietTimer.stop()
        burstTimer.stop()
        glitchStep = 0
        tearBands = []
        if (canAnimate) Qt.callLater(function() { if (emblem.canAnimate) emblem.scheduleGlitch() })
    }
    Component.onCompleted: if (canAnimate) scheduleGlitch()
    function scheduleGlitch() {
        quietTimer.interval = 1100 + Math.floor(Math.random() * 2400)
        quietTimer.restart()
    }
    function beginGlitch() {
        if (!canAnimate) return
        // Pick one eye or the title, excluding the previous target. No mirrored
        // cuts, repeating clock pattern, whole-emblem shake or full-width ghost.
        var target = Math.floor(Math.random() * 7)
        if (target === glitchRegion) target = (target + 1 + Math.floor(Math.random() * 6)) % 7
        glitchRegion = target
        if (target < 6) {
            var eye = eyes[target]
            burstArea = {x:eye.x-75+Math.random()*13, y:eye.y-12+Math.random()*17,
                         w:132+Math.random()*24, h:4+Math.random()*6}
        } else {
            burstArea = {x:236+Math.random()*30,y:52+Math.random()*25,w:145+Math.random()*30,h:4+Math.random()*6}
        }
        burstFrames = 4 + Math.floor(Math.random() * 3)
        burstFrame = 0
        burstStrength = (5 + Math.random() * 9) * (Math.random() < .5 ? -1 : 1)
        updateGlitch()
        burstTimer.restart()
    }
    function updateGlitch() {
        var decay = 1 - burstFrame / burstFrames
        var jitter = .6 + Math.random() * .4
        var offset = burstStrength * decay * jitter
        var area = burstArea
        var bands = [{x:area.x,y:area.y + burstFrame*.65,w:area.w,h:area.h,
                      shift:offset,echo:Math.random()<.3,fade:.85+Math.random()*.15}]
        if (Math.random() < .25) {
            bands.push({x:area.x+Math.random()*28,y:area.y+8+Math.random()*9,
                        w:area.w*(.35+Math.random()*.4),h:2+Math.random()*2,
                        shift:offset*.4,echo:false,fade:.6})
        }
        tearBands = bands
        glitchStep = burstFrame + 1
    }
    Timer { id: quietTimer; onTriggered: emblem.beginGlitch() }
    Timer {
        id: burstTimer
        interval: 55; repeat: true
        onTriggered: {
            emblem.burstFrame++
            if (!emblem.canAnimate || emblem.burstFrame >= emblem.burstFrames) {
                stop()
                emblem.glitchStep = 0
                emblem.tearBands = []
                if (emblem.canAnimate) emblem.scheduleGlitch()
            } else {
                emblem.updateGlitch()
                interval = 45 + Math.floor(Math.random() * 40)
            }
        }
    }
    readonly property real unit: width / 640
    readonly property var eyes: [
        {x:104,y:70},{x:118,y:128},{x:145,y:190},
        {x:536,y:70},{x:522,y:128},{x:495,y:190}
    ]
    // The outlines stay cached. Only six small pupil nodes move.
    SequentialAnimation on gaze {
        running: emblem.visible && emblem.animationsRunning
        loops: Animation.Infinite
        NumberAnimation { to: 1; duration: 2400; easing.type: Easing.InOutSine }
        NumberAnimation { to: -1; duration: 4200; easing.type: Easing.InOutSine }
        NumberAnimation { to: 0; duration: 2300; easing.type: Easing.InOutSine }
    }
    // Isolate the emblem for narrow-band tearing. This source contains no input.
    Item {
        id: artwork
        anchors.fill: parent
        Canvas {
            property real ratio: Screen.devicePixelRatio
            width: emblem.width * ratio
            height: emblem.height * ratio
            scale: 1 / ratio
            transformOrigin: Item.TopLeft
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                var c = getContext("2d")
                c.reset(); c.scale(ratio * emblem.unit, ratio * emblem.unit)
                // Fixed design coordinates preserve the eyes' aspect ratio at 4K.
                function geometry() {
                    c.beginPath()
                    c.moveTo(25,35);c.lineTo(8,8);c.lineTo(632,8);c.lineTo(615,35)
                    c.moveTo(267,426);c.lineTo(320,510);c.lineTo(373,426)
                }
                geometry();c.strokeStyle="#3A1700";c.lineWidth=9;c.stroke()
                geometry();c.strokeStyle="#FF6600";c.lineWidth=3;c.stroke()
                // A fine parallel rail gives the frame a printed instrument feel.
                c.beginPath();c.moveTo(15,15);c.lineTo(625,15)
                c.strokeStyle="#8D4300";c.lineWidth=1;c.stroke()
                function eye(x,y) {
                    c.beginPath();c.moveTo(x-70,y)
                    c.bezierCurveTo(x-20,y-29,x+20,y-29,x+70,y)
                    c.bezierCurveTo(x+20,y+29,x-20,y+29,x-70,y)
                    c.closePath()
                }
                for(var i=0;i<emblem.eyes.length;i++) {
                    var p=emblem.eyes[i]
                    eye(p.x,p.y);c.strokeStyle="#331900";c.lineWidth=6;c.stroke()
                    eye(p.x,p.y);c.strokeStyle="#FF9900";c.lineWidth=2;c.stroke()
                }
            }
        }
        Repeater {
            model: emblem.eyes
            delegate: Rectangle {
                required property var modelData
                width: 27 * emblem.unit;height: width
                x: (modelData.x - 13.5 + emblem.gaze * 3) * emblem.unit
                y: (modelData.y - 13.5) * emblem.unit
                radius: width / 2
                color: "#000000"
                border.color: "#FF9900"
                border.width: Math.max(1,1.7 * emblem.unit)
                antialiasing: true
            }
        }
        FontLoader { id: mono; source: "../assets/fonts/ShareTechMono-Regular.ttf" }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 46 * emblem.unit
            text: "SEELE"
            color: "#FF9900"
            font.family: mono.name
            font.pixelSize: 36 * emblem.unit
            font.letterSpacing: 13 * emblem.unit
            style: Text.Outline;styleColor: "#4D2400"
            renderType: Text.NativeRendering;layer.enabled: true
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 114 * emblem.unit
            text: "GEHEIMBUND\nDER\nSEELE"
            horizontalAlignment: Text.AlignHCenter
            lineHeight: 1.8
            color: "#CC7700"
            font.family: mono.name
            font.pixelSize: 14 * emblem.unit
            font.letterSpacing: 4 * emblem.unit
            renderType: Text.NativeRendering;layer.enabled: true
        }
    }
    // Only a small, changing region is sampled. The source never contains
    // the password field; inactive bursts allocate no visible strips.
    Repeater {
        model: emblem.tearBands
        delegate: Item {
            required property var modelData
            x: modelData.x * emblem.unit
            y: modelData.y * emblem.unit
            width: modelData.w * emblem.unit
            height: modelData.h * emblem.unit
            Rectangle { anchors.fill: parent; color: "#000000"; opacity: modelData.fade }
            ShaderEffectSource {
                x: modelData.shift * emblem.unit
                width: parent.width; height: parent.height
                sourceItem: artwork
                sourceRect: Qt.rect(parent.x,parent.y,parent.width,parent.height)
                live: true
                hideSource: false
                smooth: false
                opacity: modelData.fade
            }
            ShaderEffectSource {
                x: -modelData.shift * emblem.unit * .6
                width: parent.width; height: parent.height
                sourceItem: artwork
                sourceRect: Qt.rect(parent.x,parent.y,parent.width,parent.height)
                visible: modelData.echo
                opacity: .14
                live: visible
                hideSource: false
                smooth: false
            }
        }
    }
}
