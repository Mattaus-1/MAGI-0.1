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
    readonly property bool fieldMode: elapsed % 6400 >= 2900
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
        interval: 33; repeat: true; running: root.visible && root.opacity > 0
        onTriggered: {
            root.traceTick++
            root.elapsed = Date.now() - root.started
            root.fieldPhase = root.elapsed * 0.0027
            scope.requestPaint()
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
                    // Dark burgundy separators are part of the instrument, not cards.
                    for (var stripe=0;stripe<5;stripe++) {
                        var sx=stripe*300
                        c.fillStyle="#220302";c.fillRect(sx,0,65,h)
                        c.fillStyle="#2B0503";c.fillRect(sx+12,0,40,h)
                        c.fillStyle="#170302";c.fillRect(sx+65,0,14,h)
                    }
                    function hash(n,seed) {
                        var v=Math.sin(n*127.1+seed*311.7)*43758.5453
                        return (v-Math.floor(v))*2-1
                    }
                    function noise(x,seed) {
                        var n=Math.floor(x),f=x-n
                        f=f*f*(3-2*f)
                        return hash(n,seed)*(1-f)+hash(n+1,seed)*f
                    }
                    for(var channel=0;channel<5;channel++) {
                        var center=190+channel*300
                        c.beginPath()
                        for(var i=0;i<=420;i++) {
                            var t=i/420,y=t*h,dx
                            if(channel===3) {
                                dx=Math.sin(t*18+p*.9)*43+Math.sin(t*32-p*.6)*19
                            } else {
                                var seed=channel+17
                                var burst=Math.exp(-Math.pow((t-((p*.10+channel*.21)%1))/.11,2))
                                var burst2=Math.exp(-Math.pow((t-((p*.07+channel*.33+.5)%1))/.06,2))
                                // Coherent broadband noise makes the trace irregular;
                                // avoid repeated sine packets and triangular comb shapes.
                                dx=noise(t*17-p*.9,seed)*[14,39,11,0,44][channel]
                                    +noise(t*87-p*2,seed+20)*5
                                    +noise(t*45-p*1.4,seed+40)*(burst*58+burst2*34)
                            }
                            if(i===0)c.moveTo(center+dx,y);else c.lineTo(center+dx,y)
                        }
                        phosphor("#A1E5A3","#173B20",2.6)
                    }
                    c.beginPath();c.moveTo(112,0);c.lineTo(112,h)
                    c.strokeStyle="#B96C31";c.lineWidth=3;c.stroke()
                    for(var tick=0;tick<=72;tick++) {
                        c.beginPath();c.moveTo(tick%5===0?78:94,tick*15);c.lineTo(112,tick*15)
                        c.strokeStyle="#A45F2D";c.lineWidth=tick%5===0?2:1;c.stroke()
                    }
                    var sweep=(root.elapsed*.19+270)%h
                    c.beginPath();c.moveTo(0,sweep);c.lineTo(w,sweep)
                    phosphor("#CC2B22","#3B0908",2)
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
        Repeater {
            model: ["AMYGDALA","HIPPOCAMPUS","PARIETAL LOBE","MOTOR CORTEX","VISUAL CORTEX"]
            delegate: Item {
                required property string modelData
                required property int index
                x: 190+index*300
                visible: !root.fieldMode
                Text {
                    x: 44; y: 285
                    text: modelData; rotation: -90; transformOrigin: Item.TopLeft
                    color: "#DE9A4A";font.family: mono.name;font.pixelSize: 28
                    layer.enabled: true;renderType: Text.NativeRendering
                }
                Text {
                    x: 34; y: 305;text: "+0"+(index+1)
                    color: "#E1AA5C";font.family: condensed.name;font.pixelSize: 36
                    layer.enabled: true;renderType: Text.NativeRendering
                }
                Text {
                    x: 34; y: 938;text: "-0"+(index+1)
                    color: "#C38640";font.family: condensed.name;font.pixelSize: 34
                    layer.enabled: true;renderType: Text.NativeRendering
                }
            }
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
            text: "PRESSIONE QUALQUER TECLA PARA CONTINUAR"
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
