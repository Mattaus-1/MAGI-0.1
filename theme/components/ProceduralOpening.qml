import QtQuick
import QtQuick.Window

Rectangle {
    id: root
    objectName: "proceduralOpening"
    anchors.fill: parent
    color: "#000000"
    // The reference is a 4:3 instrument display, not a framed widescreen dashboard.
    readonly property real sf: Math.min(width / 1440, height / 1080)
    property int traceTick: 0
    property real fieldPhase: 0
    property double started: Date.now()
    property real elapsed: 0
    property bool looping: true
    property bool completionSent: false
    signal finished()
    readonly property bool fieldMode: elapsed % 6400 >= 2900
    readonly property real energyLevel: {
        var t=Math.max(0,Math.min(1,(elapsed%6400)/2300))
        return t*t*(3-2*t)
    }
    readonly property real energyCritical: {
        var t=Math.max(0,Math.min(1,(elapsed%6400-2050)/400))
        return t*t*(3-2*t)
    }
    readonly property real fieldConvergence: {
        if (!fieldMode) return 0
        var t = (elapsed % 6400 - 2900) / 3500
        var approach = Math.min(1, t / .32)
        var release = Math.min(1, Math.max(0, (t - .72) / .28))
        function smooth(v) { return v * v * (3 - 2 * v) }
        return smooth(approach) * (1 - smooth(release))
    }
    readonly property real fieldMixing: {
        var t = Math.max(0, Math.min(1, (fieldConvergence - .65) / .35))
        return t * t * (3 - 2 * t)
    }
    signal dismissed()
    signal advanceRequested()
    focus: visible
    Component.onCompleted: Qt.callLater(function() { root.forceActiveFocus() })
    FontLoader { id: mono; source: "../assets/fonts/ShareTechMono-Regular.ttf" }
    FontLoader { id: condensed; source: "../assets/fonts/SairaCondensed-Bold.ttf" }
    Timer {
        interval: 33; repeat: true; running: root.visible && root.opacity > 0 && !root.completionSent
        onTriggered: {
            root.traceTick++
            var next = Date.now() - root.started
            root.elapsed = root.looping ? next : Math.min(next, 6399)
            root.fieldPhase = root.elapsed * 0.0027
            scope.requestPaint()
            if (!root.looping && next >= 6400) {
                root.completionSent = true
                root.finished()
            }
        }
    }
    Item {
        id: display
        width: 1440; height: 1080
        anchors.centerIn: parent
        scale: root.sf
        transformOrigin: Item.Center
        clip: true
        Canvas {
            id: scope
            property real ratio: Math.max(1, Screen.devicePixelRatio * root.sf)
            width: 1440 * ratio; height: 1080 * ratio
            scale: 1 / ratio
            transformOrigin: Item.TopLeft
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                var c=getContext("2d");c.reset();c.scale(ratio,ratio)
                var w=1440,h=1080,p=root.fieldPhase
                function phosphor(core, halo, size) {
                    c.strokeStyle=halo;c.lineWidth=size*3.5;c.stroke()
                    c.strokeStyle=core;c.lineWidth=size;c.stroke()
                }
                if (!root.fieldMode) {
                    // Energy observation panel, reference 02:45-02:47.
                    var bottom=936, top=155, plotHeight=bottom-top
                    var growth=root.energyLevel, critical=root.energyCritical
                    var finish=Math.max(0,Math.min(1,(root.elapsed%6400-1500)/700))
                    finish=finish*finish*(3-2*finish)
                    var skew=.52, step=55
                    var levels=[.47,.39,.59,.42,.45,.52,.66,.50,.37,.48,.56,.44,
                                .58,.43,.61,.54,.47,.64,.41,.51,.55,.39,.62,.48,
                                .57,.42,.51,.63,.46,.58,.44,.55]
                    c.save();c.beginPath();c.rect(0,top-20,w,plotHeight+25);c.clip()
                    var green=c.createLinearGradient(0,bottom,0,top)
                    function heat(r,g,b,rr,gg,bb) {
                        return Qt.rgba((r+(rr-r)*critical)/255,
                                       (g+(gg-g)*critical)/255,
                                       (b+(bb-b)*critical)/255,1)
                    }
                    green.addColorStop(0,heat(50,175,163,170,5,15))
                    green.addColorStop(.6,heat(49,180,61,232,12,22))
                    green.addColorStop(1,heat(198,229,74,255,36,26))
                    for(var bar=-10;bar<29;bar++) {
                        var idx=(bar+levels.length)%levels.length
                        var bx=bar*step
                        // Retain stepped peaks during the climb, then bring
                        // every channel to the same upper limit before the cut.
                        var level=levels[idx]+(1-levels[idx])*finish
                        var bh=35+growth*(plotHeight-35)*level
                        var gap=((bar+32)%13===0 || (bar+31)%13===0)
                        if(gap) {
                            var count=Math.floor(bh/35)
                            for(var cell=0;cell<count;cell++) {
                                var low=bottom-cell*35, high=low-29
                                c.beginPath();c.moveTo(bx+(bottom-high)*skew,high)
                                c.lineTo(bx+step-5+(bottom-high)*skew,high)
                                c.lineTo(bx+step-5+(bottom-low)*skew,low)
                                c.lineTo(bx+(bottom-low)*skew,low);c.closePath()
                                c.fillStyle="#FFA000";c.fill()
                            }
                        } else {
                            var by=bottom-bh
                            c.beginPath();c.moveTo(bx+bh*skew,by)
                            c.lineTo(bx+step+bh*skew,by)
                            c.lineTo(bx+step,bottom);c.lineTo(bx,bottom);c.closePath()
                            c.fillStyle=green;c.fill()
                        }
                    }
                    // Inclined, sparsely dotted scales remain visible on the fill.
                    for(var column=-8;column<27;column++) {
                        for(var row=0;row<24;row++) {
                            var gy=top+row*34
                            var gx=column*112+(bottom-gy)*skew
                            c.fillStyle="rgba(255,168,41,.64)"
                            c.fillRect(gx,gy,9,2)
                        }
                    }
                    c.restore()
                    for(var dash=0;dash<84;dash++) {
                        var dx=dash*18
                        c.beginPath();c.moveTo(dx,top-15);c.lineTo(dx+8,top-30)
                        c.strokeStyle="#F79D21";c.lineWidth=dash%7===0?4:2;c.stroke()
                        c.beginPath();c.moveTo(dx,bottom-8);c.lineTo(dx+8,bottom-24)
                        c.strokeStyle="#F6D797";c.lineWidth=2;c.stroke()
                        c.fillStyle="#78DB73"
                        c.fillRect(dx,bottom+14,2,dash%5===0?22:10)
                    }
                    c.beginPath();c.moveTo(0,bottom+5);c.lineTo(w,bottom+5)
                    phosphor("#5CF2A1","#143E28",2)
                } else {
                    var cy=540+Math.sin(p*.65)*65
                    var cx=720+Math.sin(p*.5)*80
                    // Reference-style horizontal green/red lines stay straight.
                    for(var row=-10;row<=10;row++) {
                        var gy=cy+row*44
                        c.beginPath();c.moveTo(218,gy);c.lineTo(cx-24,gy)
                        c.moveTo(cx+24,gy);c.lineTo(w,gy)
                        phosphor(row>=0?"#A24F2C":"#67B17D",row>=0?"#2B130C":"#10271A",1.7)
                    }
                    // Two traveling local rotations deform the whole bundle,
                    // producing broad asymmetric knots instead of a thin braid.
                    var mixing=root.fieldMixing
                    var vortex1x=cx-145+Math.sin(p*.7)*120
                    var vortex1y=cy-55+Math.sin(p*.8)*55
                    var vortex2x=cx+175+Math.cos(p*.6)*110
                    var vortex2y=cy+45+Math.cos(p*.9)*50
                    var strength1=mixing*(2.15+.6*Math.sin(p*1.2))
                    var strength2=-mixing*(2.3+.55*Math.cos(p*1.1))
                    function distort(x,y) {
                        var dx=x-vortex1x,dy=y-vortex1y
                        var envelope=Math.exp(-(dx*dx/78400+dy*dy/48400))
                        var angle=envelope*strength1
                        var cosine=Math.cos(angle),sine=Math.sin(angle)
                        x=vortex1x+dx*cosine-dy*sine
                        y=vortex1y+dx*sine+dy*cosine
                        dx=x-vortex2x;dy=y-vortex2y
                        envelope=Math.exp(-(dx*dx/67600+dy*dy/40000))
                        angle=envelope*strength2
                        cosine=Math.cos(angle);sine=Math.sin(angle)
                        return {x:vortex2x+dx*cosine-dy*sine,
                                y:vortex2y+dx*sine+dy*cosine}
                    }
                    function flowingCurve(x0,y0,x1,y1,x2,y2,x3,y3,first) {
                        for(var sample=0;sample<=120;sample++) {
                            var t=sample/120,u=1-t
                            var x=u*u*u*x0+3*u*u*t*x1+3*u*t*t*x2+t*t*t*x3
                            var y=u*u*u*y0+3*u*u*t*y1+3*u*t*t*y2+t*t*t*y3
                            var point=distort(x,y)
                            if(first && sample===0)c.moveTo(point.x,point.y)
                            else c.lineTo(point.x,point.y)
                        }
                    }
                    // Nested upper/lower U-contours match the reference's
                    // potential-field shapes; avoid the old pinched mesh.
                    for(var contour=0;contour<12;contour++) {
                        var span=46+contour*69
                        var separation=1-root.fieldConvergence
                        // Overshoot reverses the gap so opposing curves cross instead
                        // of stopping at contact. Phase offsets form a small braid.
                        var mix=root.fieldMixing
                        var gap=108/(1+contour*.52)*separation-mix*(28+contour*3)
                        var breathe=Math.sin(p*.7+contour*.13)*6*separation
                        var weave=Math.sin(p*1.7+contour*.64)*mix*(15+contour*1.2)
                        var drift=Math.sin(p*1.1+contour*.4)*mix*(30+contour*3)
                        var upper=cy-gap+breathe+weave, lower=cy+gap+breathe-weave*.85
                        var upperHub=cx+drift, lowerHub=cx-drift
                        var left=cx-span, right=cx+span
                        c.beginPath()
                        if(mixing > .001) {
                            flowingCurve(left,70,left,upper-90,left,upper,upperHub,upper,true)
                            flowingCurve(upperHub,upper,right,upper,right,upper-90,right,70,false)
                            flowingCurve(left,1020,left,lower+90,left,lower,lowerHub,lower,true)
                            flowingCurve(lowerHub,lower,right,lower,right,lower+90,right,1020,false)
                        } else {
                            c.moveTo(left,70)
                            c.bezierCurveTo(left,upper-90,left,upper,upperHub,upper)
                            c.bezierCurveTo(right,upper,right,upper-90,right,70)
                            c.moveTo(left,1020)
                            c.bezierCurveTo(left,lower+90,left,lower,lowerHub,lower)
                            c.bezierCurveTo(right,lower,right,lower+90,right,1020)
                        }
                        phosphor("#D4D69E","#2F3020",2)
                    }
                    c.beginPath();c.moveTo(108,60);c.lineTo(108,1020)
                    c.moveTo(0,cy);c.lineTo(w,cy)
                    phosphor("#E0E3C5","#31342C",2.4)
                    for(var axis=-9;axis<=9;axis++) {
                        var ay=cy-axis*44
                        c.beginPath();c.moveTo(108,ay);c.lineTo(132,ay)
                        c.strokeStyle="#DFDFC2";c.lineWidth=2;c.stroke()
                    }
                }
            }
        }
        Item {
            anchors.fill: parent
            visible: !root.fieldMode
            component Caption: Rectangle {
                id: caption
                property string label: ""
                property real textSize: 36
                property color accent: "#F99A18"
                color: "#000000"
                border.color: accent
                border.width: 2
                height: 66
                Text {
                    anchors.fill: parent;anchors.margins: 5
                    text: caption.label
                    color: caption.accent;font.family: condensed.name
                    font.pixelSize: caption.textSize;fontSizeMode: Text.Fit
                    minimumPixelSize: 12
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    layer.enabled: true
                }
            }
            Caption { x:18;y:28;width:620;height:100;textSize:65;label:"ENERGY OBSERVATIONAL DATA" }
            Caption { x:1090;y:27;width:332;height:90;textSize:41;label:root.energyCritical>=1?"ENERGY LIMIT: REACHED":"BLOOD TYPE: ANALYZING";accent:root.energyCritical>=1?"#FF3025":"#F99A18";visible:root.elapsed%6400>2150 }
            Caption { x:1165;y:177;width:257;height:64;textSize:35;label:"RADIOACTIVITY: NEGATIVE" }
            Caption { x:1165;y:253;width:257;height:64;textSize:35;label:"RADIANT HEAT: NEGATIVE";visible:root.elapsed%6400>2150 }
            Caption { x:18;y:984;width:485;height:74;textSize:46;label:"HIGH LEVEL ENERGY FIELD APPROACHING" }
            Caption { x:518;y:984;width:572;height:74;textSize:44;label:"GENERATING POINT: TERMINAL DOGMA 00" }
            Caption { x:1105;y:984;width:317;height:74;textSize:47;label:"OBSERVED BY MAGI" }
        }
        Repeater {
            model: 19
            delegate: Text {
                required property int index
                visible: root.fieldMode
                x: 144; y: 540+Math.sin(root.fieldPhase*.65)*65+(index-9)*44-18
                text: 90-index*10
                color: "#DFE0C4";font.family: condensed.name;font.pixelSize: 29
                layer.enabled: true;renderType: Text.NativeRendering
            }
        }
        Repeater {
            model: 4
            delegate: Text {
                required property int index
                visible: root.fieldMode
                x: index%2===0?610:1050;y:index<2?80:920
                text: (index%2===0?"+":"−")+("00000000"+((root.traceTick*7919+index*83476)%100000000)).slice(-8)
                color: "#E4E8CF";font.family: condensed.name;font.pixelSize: 62
                layer.enabled: true;renderType: Text.NativeRendering
            }
        }
        Text {
            x: 8;y: 1030
            visible: root.fieldMode
            text: "PSYCHOGRAPHIC DISPLAY"
            color: "#6B633D";font.family: mono.name;font.pixelSize: 15
            layer.enabled: true
        }
    }
    Rectangle {
        anchors.bottom: parent.bottom;anchors.horizontalCenter: parent.horizontalCenter
        width: hint.implicitWidth+28;height: 30;color: "#000000"
        Text {
            id: hint;anchors.centerIn: parent
            text: "PRESSIONE QUALQUER TECLA PARA PULAR"
            color: "#9B733C";font.family: mono.name;font.pixelSize: Math.max(10,12*root.sf)
            font.letterSpacing: 2;layer.enabled: true
        }
    }
    MouseArea { anchors.fill: parent; onClicked: root.forceActiveFocus() }
    Keys.onPressed: function(event) {
        event.accepted = true
        if (!event.isAutoRepeat) root.advanceRequested()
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
