import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic

Rectangle {
    id: root
    objectName: "emergencyOverlay"
    anchors.fill: parent
    color: "#000000"
    visible: false
    focus: visible
    property real scaleF: 1.0
    readonly property int lockDuration: 5000
    readonly property int displayDuration: 9000
    property double startedAt: 0
    property int elapsedMs: 0
    property int dataTick: 0
    property real entrance: 0
    property real stripeOffset: 0
    property real signalSweep: 0
    property real pulse: 0
    property bool exiting: false
    readonly property bool locked: visible && elapsedMs < lockDuration
    readonly property int secondsRemaining: Math.max(0, Math.ceil((lockDuration - elapsedMs) / 1000))
    readonly property real layoutScale: Math.max(0.25, Math.min(width / 1680, height / 945))
    readonly property real renderRatio: Math.max(1, Math.min(4, Screen.devicePixelRatio))
    signal dismissed()

    function show() {
        exitAnimation.stop()
        opacity = 1
        exiting = false
        elapsedMs = 0
        dataTick = 0
        entrance = 0
        startedAt = Date.now()
        visible = true
        forceActiveFocus()
        entryAnimation.restart()
        hideTimer.restart()
    }
    function dismiss() {
        // Refresh from wall time even when a rendering frame delayed the UI timer.
        elapsedMs = Math.max(elapsedMs, Date.now() - startedAt)
        if (!visible || locked || exiting) return false
        exiting = true
        hideTimer.stop()
        exitAnimation.restart()
        return true
    }
    Keys.onPressed: function(event) {
        event.accepted = true
        if (!event.isAutoRepeat) root.dismiss()
    }
    Keys.onReleased: function(event) { event.accepted = true }
    MouseArea {
        anchors.fill: parent
        cursorShape: root.locked ? Qt.WaitCursor : Qt.PointingHandCursor
        onClicked: root.dismiss()
        onWheel: function(wheel) { wheel.accepted = true }
    }
    Timer {
        interval: 100; repeat: true; running: root.visible && !root.exiting
        onTriggered: { root.elapsedMs = Date.now() - root.startedAt; root.dataTick++ }
    }
    Timer {
        id: hideTimer
        interval: root.displayDuration
        onTriggered: { root.elapsedMs = Math.max(root.elapsedMs, root.displayDuration); root.dismiss() }
    }
    NumberAnimation { id: entryAnimation; target: root; property: "entrance"; from: 0; to: 1; duration: 360; easing.type: Easing.OutCubic }
    SequentialAnimation {
        id: exitAnimation
        NumberAnimation { target: root; property: "opacity"; to: 0; duration: 180 }
        ScriptAction { script: { root.visible = false; root.dismissed() } }
    }
    NumberAnimation on stripeOffset { from: 0; to: 56 * root.layoutScale; duration: 1150; loops: Animation.Infinite; running: root.visible }
    NumberAnimation on signalSweep { from: -2; to: 10; duration: 2450; loops: Animation.Infinite; running: root.visible }
    SequentialAnimation on pulse {
        loops: Animation.Infinite; running: root.visible
        NumberAnimation { from: 0; to: 1; duration: 1100; easing.type: Easing.InOutSine }
        NumberAnimation { from: 1; to: 0; duration: 1100; easing.type: Easing.InOutSine }
    }
    FontLoader { id: mono; source: "../assets/fonts/ShareTechMono-Regular.ttf" }
    FontLoader { id: bold; source: "../assets/fonts/SairaCondensed-Bold.ttf" }

    // Native scene-graph geometry: only four strip transforms move each frame.
    component MovingStripes: Item {
        id: stripe
        height: 19 * root.layoutScale
        clip: true
        Item {
            x: root.stripeOffset - 56 * root.layoutScale
            width: parent.width + 112 * root.layoutScale; height: parent.height
            Repeater {
                model: Math.ceil(stripe.width / (56 * root.layoutScale)) + 3
                Rectangle {
                    required property int index
                    x: index * 56 * root.layoutScale; y: -25 * root.layoutScale
                    width: 27 * root.layoutScale; height: 70 * root.layoutScale
                    rotation: -45
                    color: "#FF6600"
                }
            }
        }
    }
    MovingStripes { width: root.width; y: 0 * root.layoutScale }
    MovingStripes { width: root.width; y: root.height - height }
    MovingStripes { width: root.height; x: height; rotation: 90; transformOrigin: Item.TopLeft }
    MovingStripes { width: root.height; x: root.width; rotation: 90; transformOrigin: Item.TopLeft }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 19 * root.layoutScale
        color: "#CC7700"
        opacity: root.visible ? 0.025 + root.pulse * 0.045 : 0
    }

    Item {
        id: stage
        objectName: "emergencyStage"
        width: 1680 * root.layoutScale; height: 945 * root.layoutScale
        anchors.centerIn: parent
        scale: 1
        opacity: root.entrance

        // Draw the contours once at output resolution, then move the cached
        // texture. No full-screen canvas is repainted on animation frames.
        Canvas {
            id: waves
            x: -12 * root.layoutScale; y: 205 * root.layoutScale
            width: 1704 * root.layoutScale * root.renderRatio; height: 665 * root.layoutScale * root.renderRatio
            scale: 1 / root.renderRatio
            transformOrigin: Item.TopLeft
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                var c = getContext("2d"); c.reset(); c.scale(root.renderRatio * root.layoutScale, root.renderRatio * root.layoutScale)
                for (var band = 0; band < 4; band++) {
                    for (var line = 0; line < 15; line++) {
                        c.strokeStyle = Qt.rgba(0.92, 0.025, 0.01, 0.07 + line / 130)
                        c.lineWidth = 1.1
                        c.beginPath()
                        for (var x = 0; x <= 1704; x += 5) {
                            var y = 35 + band * 178 + Math.sin(x * 0.012 + band * 2) * 27 + Math.sin(x * 0.038 + line * 0.24) * (8 + line) + Math.sin(x * 0.10) * 3
                            if (x === 0) c.moveTo(x, y); else c.lineTo(x, y)
                        }
                        c.stroke()
                    }
                }
            }
            opacity: 0.82
            transform: Translate { x: root.pulse * 14 * root.layoutScale; y: root.pulse * 5 * root.layoutScale }
        }

        component Label: Text {
            renderType: Text.NativeRendering
            layer.enabled: text.length > 0

            color: "#FF6600"
            font.family: mono.name
            font.pixelSize: 15 * root.layoutScale
            font.hintingPreference: Font.PreferNoHinting
        }
        component Meter: Item {
            id: meter
            property int channel: 0
            property bool active: true
            property real level: (Math.sin(root.dataTick * 0.27 + channel * 1.8) + 1) * 0.35 + 0.2
            width: 75 * root.layoutScale; height: 12 * root.layoutScale
            Row {
                spacing: 2 * root.layoutScale
                Repeater {
                    model: meter.active ? 12 : 0
                    Rectangle {
                        required property int index
                        width: 4 * root.layoutScale; height: 12 * root.layoutScale
                        color: "#FF6600"
                        opacity: index < meter.level * 12 ? 0.9 : 0.16
                        Behavior on opacity { NumberAnimation { duration: 170 } }
                    }
                }
            }
        }
        component Panel: Rectangle {
            id: panel
            property string title: ""
            property var lines: []
            property int appearDelay: 0
            property bool diagnostics: false
            color: "#f2030000"
            border.color: "#B34700"; border.width: 1 * root.layoutScale
            clip: true
            opacity: root.elapsedMs >= appearDelay ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            Label { x: 12 * root.layoutScale; y: 7 * root.layoutScale; text: panel.title; font.pixelSize: 14 * root.layoutScale; font.letterSpacing: 1 * root.layoutScale }
            Rectangle { x: 0 * root.layoutScale; y: 30 * root.layoutScale; width: parent.width; height: 1 * root.layoutScale; color: "#B34700" }
            Column {
                x: 12 * root.layoutScale; y: 39 * root.layoutScale; spacing: 3 * root.layoutScale
                Repeater {
                    model: panel.lines
                    delegate: Item {
                        id: diagnosticRow
                        required property var modelData
                        required property int index
                        width: panel.width - 24 * root.layoutScale; height: 22 * root.layoutScale
                        opacity: root.elapsedMs >= panel.appearDelay + index * 65 ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 180 } }
                        Label {
                            text: diagnosticRow.modelData[0]
                            width: panel.diagnostics ? 126 * root.layoutScale : parent.width * 0.64
                            height: 22 * root.layoutScale; verticalAlignment: Text.AlignVCenter; font.pixelSize: 14 * root.layoutScale
                            elide: Text.ElideRight
                        }
                        Meter { x: 128 * root.layoutScale; y: 5 * root.layoutScale; channel: diagnosticRow.index; visible: panel.diagnostics; active: panel.diagnostics }
                        Text {
                            renderType: Text.NativeRendering
                            layer.enabled: text.length > 0

                            anchors.right: parent.right
                            text: diagnosticRow.modelData[1]
                            height: 22 * root.layoutScale; verticalAlignment: Text.AlignVCenter
                            color: "#FF6600"; font.family: bold.name; font.pixelSize: 20 * root.layoutScale
                        }
                    }
                }
            }
        }
        component HexBadge: Item {
            property string label: "WARNING"
            property bool filled: false
            width: 240 * root.layoutScale; height: 80 * root.layoutScale
            Canvas {
                width: parent.width * root.renderRatio
                height: parent.height * root.renderRatio
                scale: 1 / root.renderRatio
                transformOrigin: Item.TopLeft
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
                onPaint: {
                    var c = getContext("2d"); c.reset(); c.scale(root.renderRatio * root.layoutScale, root.renderRatio * root.layoutScale)
                    c.strokeStyle = "#FF6600"; c.lineWidth = 2.3
                    c.fillStyle = parent.filled ? "#FF6600" : "#000000"
                    var w = parent.width / root.layoutScale, h = parent.height / root.layoutScale
                    c.beginPath(); c.moveTo(25, 3); c.lineTo(w-25, 3); c.lineTo(w-3,h/2); c.lineTo(w-25,h-3); c.lineTo(25,h-3); c.lineTo(3,h/2); c.closePath(); c.fill(); c.stroke()
                }
            }
            Text {
                renderType: Text.NativeRendering
                layer.enabled: text.length > 0

                anchors.centerIn: parent; width: parent.width - 40 * root.layoutScale; height: parent.height - 12 * root.layoutScale
                text: parent.label; color: parent.filled ? "#000000" : "#FF6600"
                font.family: bold.name; font.pixelSize: 27 * root.layoutScale; minimumPixelSize: 14 * root.layoutScale
                fontSizeMode: Text.Fit
                horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            }
        }

        component DangerTape: Rectangle {
            color: "#FF6600"
            clip: true
            height: 28 * root.layoutScale
            Row {
                id: tapeRow
                spacing: 0
                Text {
                    id: tapeText
                    text: "  DANGER  /  ACCESS DENIED  /  ERROR  /"
                    color: "#000000"; font.family: bold.name
                    font.pixelSize: 24 * root.layoutScale
                    font.letterSpacing: 1.5 * root.layoutScale
                    renderType: Text.NativeRendering
                    layer.enabled: text.length > 0
                }
                Text { text: tapeText.text; color: tapeText.color; font: tapeText.font; renderType: Text.NativeRendering
            layer.enabled: text.length > 0 }
                Text { text: tapeText.text; color: tapeText.color; font: tapeText.font; renderType: Text.NativeRendering
            layer.enabled: text.length > 0 }
                NumberAnimation on x { from: 0; to: -tapeText.implicitWidth; duration: 4200; loops: Animation.Infinite; running: root.visible }
            }
        }

        Rectangle { x: 40 * root.layoutScale; y: 34 * root.layoutScale; width: 1600 * root.layoutScale; height: 35 * root.layoutScale; color: "#dd000000"; border.color: "#A34200" }
        Label { x: 70 * root.layoutScale; y: 37 * root.layoutScale; text: "NERV // MAGI SYSTEM v3.31"; font.pixelSize: 19 * root.layoutScale; font.letterSpacing: 2 * root.layoutScale }
        Label { x: 1335 * root.layoutScale; y: 38 * root.layoutScale; text: "TOKYO-3    第3新東京市"; font.pixelSize: 17 * root.layoutScale }
        Panel { x: 130 * root.layoutScale; y: 82 * root.layoutScale; width: 275 * root.layoutScale; height: 130 * root.layoutScale; appearDelay: 0; title: "MAGI SYSTEM // MAIN CONTROL"; lines: [["○ MELCHIOR-1", "OFFLINE"], ["○ BALTHASAR-2", "OFFLINE"], ["○ CASPER-3", "OFFLINE"]] }
        Text {
            renderType: Text.NativeRendering
            layer.enabled: text.length > 0
            x: 40 * root.layoutScale; y: 100 * root.layoutScale; text: "警\n報"; color: "#FF6600"; font.family: bold.name; font.pixelSize: 42 * root.layoutScale; lineHeight: 0.85 }
        HexBadge {
            x: 425 * root.layoutScale; y: 84 * root.layoutScale
            width: 170 * root.layoutScale; height: 112 * root.layoutScale; label: ""
            DangerIcon { anchors.centerIn: parent; width: 92 * root.layoutScale; height: 92 * root.layoutScale; fontFamily: bold.name; solid: true }
        }
        HexBadge {
            x: 1085 * root.layoutScale; y: 84 * root.layoutScale
            width: 170 * root.layoutScale; height: 112 * root.layoutScale; label: ""
            DangerIcon { anchors.centerIn: parent; width: 92 * root.layoutScale; height: 92 * root.layoutScale; fontFamily: bold.name }
        }
        DangerTape { x: 425 * root.layoutScale; y: 205 * root.layoutScale; width: 830 * root.layoutScale }
        Repeater {
            model: 6
            delegate: DangerIcon {
                required property int index
                x: (index < 3 ? 350 : 1228) * root.layoutScale
                y: (252 + (index % 3) * 126) * root.layoutScale
                width: 78 * root.layoutScale; height: 106 * root.layoutScale
                label: index % 3 === 0 ? "DANGER" : (index % 3 === 1 ? "ERROR" : "HALT")
                fontFamily: bold.name
                solid: index % 3 === 0
                opacity: root.elapsedMs >= index * 65 ? 0.68 + root.pulse * 0.32 : 0
            }
        }
        HexBadge { x: 580 * root.layoutScale; y: 32 * root.layoutScale; width: 515 * root.layoutScale; height: 166 * root.layoutScale; filled: true; label: "" }
        Text {
            renderType: Text.NativeRendering
            layer.enabled: text.length > 0
            x: 635 * root.layoutScale; y: 38 * root.layoutScale; width: 405 * root.layoutScale; height: 84 * root.layoutScale; text: "非常事態"; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; color: "#000000"; font.family: "Noto Sans CJK JP"; font.weight: Font.Black; font.pixelSize: 61 * root.layoutScale }
        Text {
            renderType: Text.NativeRendering
            layer.enabled: text.length > 0
            x: 640 * root.layoutScale; y: 121 * root.layoutScale; width: 395 * root.layoutScale; height: 64 * root.layoutScale; text: "EMERGENCY\nCONDITION RED"; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; color: "#000000"; font.family: bold.name; font.pixelSize: 30 * root.layoutScale; fontSizeMode: Text.Fit; lineHeight: 0.8 }
        Panel { x: 1275 * root.layoutScale; y: 78 * root.layoutScale; width: 315 * root.layoutScale; height: 148 * root.layoutScale; appearDelay: 80; title: "SYSTEM STATUS   状態"; lines: [["MAGI CONSENSUS", "REJECTED"], ["A.T. FIELD CTRL", "FAILURE"], ["SYNC RATIO", "00.0 %"], ["ACCESS CONTROL", "DENIED"]] }

        Panel { x: 45 * root.layoutScale; y: 255 * root.layoutScale; width: 285 * root.layoutScale; height: 100 * root.layoutScale; appearDelay: 100; title: "SUBJECT REGISTRY   人事ファイル"; lines: [["SUBJECT", "01"]] }
        Panel { x: 45 * root.layoutScale; y: 369 * root.layoutScale; width: 285 * root.layoutScale; height: 96 * root.layoutScale; appearDelay: 160; title: "AUTHENTICATION CODE  認証コード"; lines: [["AUTHENTICATION", "FAILED"]] }
        Panel { x: 45 * root.layoutScale; y: 488 * root.layoutScale; width: 285 * root.layoutScale; height: 120 * root.layoutScale; appearDelay: 220; title: "SYSTEM SYNCHRONIZATION"; lines: [["SYNC RATIO", "00.0 %"], ["PILOT SYNC", "LOST"]] }
        Panel { x: 45 * root.layoutScale; y: 630 * root.layoutScale; width: 285 * root.layoutScale; height: 150 * root.layoutScale; appearDelay: 280; title: "A.T. FIELD ANALYSIS"; lines: [["FIELD STATUS", "FAILURE"], ["STABILITY", "00.0 %"], ["PATTERN", "RED"]] }

        Item {
            id: mainAlert
            x: 460 * root.layoutScale; y: 240 * root.layoutScale; width: 750 * root.layoutScale; height: 247 * root.layoutScale
            opacity: 1
            Behavior on opacity { NumberAnimation { duration: 240 } }
            transform: Translate { y: (1 - root.entrance) * 16 * root.layoutScale }
            Rectangle { anchors.fill: parent; color: "#f6000000"; border.color: "#FF6600"; border.width: 3 * root.layoutScale }
            Text {
                renderType: Text.NativeRendering
                layer.enabled: text.length > 0
                x: 35 * root.layoutScale; y: 20 * root.layoutScale; text: "SECURITY LEVEL : RED"; color: "#FF6600"; font.family: bold.name; font.pixelSize: 27 * root.layoutScale }
            Text {
                renderType: Text.NativeRendering
                layer.enabled: text.length > 0
                x: 495 * root.layoutScale; y: 20 * root.layoutScale; text: root.locked ? "SECURITY : CHECK" : "ACCESS : DENIED"; color: "#FF6600"; font.family: bold.name; font.pixelSize: 27 * root.layoutScale }
            Text {
                renderType: Text.NativeRendering
                layer.enabled: text.length > 0
                x: 306 * root.layoutScale; y: -8 * root.layoutScale; width: 150 * root.layoutScale; text: "NERV"; horizontalAlignment: Text.AlignHCenter; color: "#FF6600"; font.family: bold.name; font.pixelSize: 61 * root.layoutScale }
            Rectangle { x: 37 * root.layoutScale; y: 87 * root.layoutScale; width: 680 * root.layoutScale; height: 110 * root.layoutScale; color: "#000000"; border.color: "#FF6600"; border.width: 2 * root.layoutScale }
            Rectangle { x: 32 * root.layoutScale; y: 82 * root.layoutScale; width: 690 * root.layoutScale; height: 120 * root.layoutScale; color: "transparent"; border.color: "#FF6600"; border.width: 5 * root.layoutScale; opacity: 0.08 + root.pulse * 0.12 }
            DangerIcon { z: 3; x: 59 * root.layoutScale; y: 98 * root.layoutScale; width: 80 * root.layoutScale; height: 84 * root.layoutScale; label: ""; solid: true }
            DangerIcon { z: 3; x: 613 * root.layoutScale; y: 98 * root.layoutScale; width: 80 * root.layoutScale; height: 84 * root.layoutScale; label: "" }
            Text {
                objectName: "emergencyPrimaryError"
                renderType: Text.NativeRendering
                layer.enabled: text.length > 0
                x: 148 * root.layoutScale; y: 80 * root.layoutScale
                width: 455 * root.layoutScale; height: 120 * root.layoutScale
                text: "ERROR"
                horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                color: "#FF6600"; font.family: bold.name
                font.pixelSize: 142 * root.layoutScale
                fontSizeMode: Text.HorizontalFit
                font.letterSpacing: 5 * root.layoutScale
            }
            Text {
                renderType: Text.NativeRendering
                layer.enabled: text.length > 0
                x: 35 * root.layoutScale; y: 197 * root.layoutScale; width: 680 * root.layoutScale; height: 48 * root.layoutScale; text: "///  FINAL GATE LOCKED  ///"; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; color: "#FF6600"; font.family: bold.name; font.pixelSize: 36 * root.layoutScale; font.letterSpacing: 4 * root.layoutScale }
            // Sweep is clipped to the error plate and uses native geometry.
            Item {
                x: 39 * root.layoutScale; y: 89 * root.layoutScale; width: 676 * root.layoutScale; height: 106 * root.layoutScale; clip: true
                Rectangle { x: (root.signalSweep + 2) / 12 * (parent.width + 90 * root.layoutScale) - 90 * root.layoutScale; width: 70 * root.layoutScale; height: parent.height; color: "#FF6600"; opacity: 0.10 }
            }
        }
        Row {
            x: 455 * root.layoutScale; y: 492 * root.layoutScale; spacing: 10 * root.layoutScale
            opacity: root.elapsedMs >= 150 ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 230 } }
            HexBadge { label: "MELCHIOR-1\nREJECTED" }
            HexBadge { label: "BALTHASAR-2\nREJECTED" }
            HexBadge { label: "CASPER-3\nREJECTED" }
        }
        Button {
            id: retryButton
            objectName: "emergencyRetryButton"
            x: 580 * root.layoutScale; y: 585 * root.layoutScale; width: 515 * root.layoutScale; height: 72 * root.layoutScale
            padding: 8 * root.layoutScale
            enabled: !root.locked && !root.exiting
            Accessible.name: root.locked ? "Aguarde a verificação" : "Tentar autenticação novamente"
            background: Rectangle {
                color: retryButton.hovered || retryButton.visualFocus ? "#2A1100" : "#f0000000"
                border.color: root.locked ? "#CC7700" : "#FF6600"; border.width: 2 * root.layoutScale
                Rectangle {
                    anchors.bottom: parent.bottom; height: 3 * root.layoutScale
                    width: parent.width * Math.min(1, root.elapsedMs / root.lockDuration)
                    color: root.locked ? "#FF6600" : "#FF6600"
                    Behavior on width { NumberAnimation { duration: 100 } }
                }
            }
            contentItem: Column {
                spacing: 0 * root.layoutScale
                Text {
                    renderType: Text.NativeRendering
                    layer.enabled: text.length > 0
                    width: parent.width; height: 39 * root.layoutScale; text: root.locked ? "VERIFICANDO ACESSO  ·  " + root.secondsRemaining + "s" : "TENTAR NOVAMENTE  [ ENTER ]"; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; color: root.locked ? "#FF9900" : "#FF6600"; font.family: bold.name; font.pixelSize: 29 * root.layoutScale; font.letterSpacing: 1 * root.layoutScale }
                Label { width: parent.width; height: 17 * root.layoutScale; text: root.locked ? "PROTOCOLO MAGI · AGUARDE" : "認証失敗 · ACESSO NEGADO"; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 12 * root.layoutScale; color: root.locked ? "#CC7700" : "#FF6600" }
            }
            onClicked: root.dismiss()
        }

        Repeater {
            model: 12
            delegate: HexBadge {
                id: warningTile
                required property int index
                objectName: "emergencyWarningTile" + index
                x: (405 + (index % 4) * 218) * root.layoutScale
                y: (679 + Math.floor(index / 4) * 61) * root.layoutScale
                width: 208 * root.layoutScale; height: 60 * root.layoutScale
                label: ""
                opacity: root.elapsedMs < 140 + index * 28 ? 0 : 0.64 + 0.36 * Math.max(0, 1 - Math.abs(root.signalSweep - (index % 4) * 2 - Math.floor(index / 4) * .5) / 2)
                DangerIcon {
                    x: 20 * root.layoutScale; y: 9 * root.layoutScale
                    width: 46 * root.layoutScale; height: 42 * root.layoutScale
                    label: ""; solid: warningTile.index % 3 === 0
                }
                Text {
                    x: 76 * root.layoutScale; y: 4 * root.layoutScale
                    width: 106 * root.layoutScale; height: 34 * root.layoutScale
                    text: warningTile.index % 3 === 0 ? "DANGER" : "ERROR"
                    color: "#FF6600"; font.family: bold.name; font.pixelSize: 32 * root.layoutScale
                    horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                    fontSizeMode: Text.Fit; renderType: Text.NativeRendering
            layer.enabled: text.length > 0
                }
                Label {
                    x: 76 * root.layoutScale; y: 36 * root.layoutScale
                    width: 106 * root.layoutScale; height: 16 * root.layoutScale
                    text: "AUTH / E-" + ("00" + (warningTile.index + 1)).slice(-2)
                    font.pixelSize: 10 * root.layoutScale; color: "#CC7700"
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }
        Panel { x: 1320 * root.layoutScale; y: 255 * root.layoutScale; width: 310 * root.layoutScale; height: 209 * root.layoutScale; appearDelay: 120; title: "SYSTEM LOG   ログ"; lines: [["> MELCHIOR-1", "OFFLINE"], ["> BALTHASAR-2", "OFFLINE"], ["> CASPER-3", "OFFLINE"], ["> AUTHENTICATION", "FAILED"], ["> ACCESS CONTROL", "DENIED"], ["> RETRY", "STANDBY"]] }
        Panel { x: 1320 * root.layoutScale; y: 480 * root.layoutScale; width: 310 * root.layoutScale; height: 126 * root.layoutScale; appearDelay: 250; diagnostics: true; title: "CORE DIAGNOSTICS   中核診断"; lines: [["CONTROL", "FAILURE"], ["DATA", "FAILURE"], ["SAFETY", "FAILURE"]] }
        Panel { x: 1320 * root.layoutScale; y: 627 * root.layoutScale; width: 310 * root.layoutScale; height: 143 * root.layoutScale; appearDelay: 340; title: "EMERGENCY PROTOCOL"; lines: [["GATE SEQUENCE", "LOCKED"], ["A.T. FIELD", "INACTIVE"], ["PILOT SYNC", "LOST"], ["RETRY PROTOCOL", "STANDBY"]] }
        Rectangle { x: 40 * root.layoutScale; y: 894 * root.layoutScale; width: 1600 * root.layoutScale; height: 1 * root.layoutScale; color: "#B34700" }
        Label { x: 48 * root.layoutScale; y: 904 * root.layoutScale; text: root.locked ? "VERIFICAÇÃO EM ANDAMENTO · CONTROLES LIBERADOS EM " + root.secondsRemaining + "s" : "PRESSIONE UMA TECLA OU CLIQUE PARA TENTAR NOVAMENTE"; color: root.locked ? "#FF9900" : "#FF6600"; font.pixelSize: 16 * root.layoutScale; font.letterSpacing: 1 * root.layoutScale }
        Label { x: 1230 * root.layoutScale; y: 904 * root.layoutScale; text: "MAGI 0/3 · " + ("0000" + root.dataTick * 17).slice(-4) + " · ERROR"; font.pixelSize: 16 * root.layoutScale }
    }
}
