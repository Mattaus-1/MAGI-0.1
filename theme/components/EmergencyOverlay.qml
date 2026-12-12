import QtQuick

Rectangle {
    id: root
    objectName: "emergencyOverlay"
    anchors.fill: parent
    color: "#E20A18"
    visible: false
    focus: visible
    clip: true
    property real scaleF: 1.0
    readonly property int lockDuration: 5000
    readonly property int displayDuration: 9000
    property double startedAt: 0
    property int elapsedMs: 0
    property bool exiting: false
    readonly property bool locked: visible && elapsedMs < lockDuration
    // Long, direct cuts, like the DANGER -> ERROR cards in the reference.
    readonly property bool dangerPhase: elapsedMs % 2600 < 1350
    readonly property real layoutScale: Math.max(.25, Math.min(width / 1920, height / 1080))
    signal dismissed()

    function show() {
        exitAnimation.stop()
        opacity = 1
        exiting = false
        elapsedMs = 0
        startedAt = Date.now()
        visible = true
        forceActiveFocus()
        hideTimer.restart()
    }
    function dismiss() {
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
        interval: 40
        repeat: true
        running: root.visible && !root.exiting
        onTriggered: root.elapsedMs = Date.now() - root.startedAt
    }
    Timer {
        id: hideTimer
        interval: root.displayDuration
        onTriggered: { root.elapsedMs = Math.max(root.elapsedMs, root.displayDuration); root.dismiss() }
    }
    SequentialAnimation {
        id: exitAnimation
        NumberAnimation { target: root; property: "opacity"; to: 0; duration: 120 }
        ScriptAction { script: { root.visible = false; root.dismissed() } }
    }
    component AlertStamp: Rectangle {
        width: root.width * .195
        height: root.height * .082
        color: "transparent"
        border.color: "#FFFFFF"
        border.width: Math.max(2, 4 * root.layoutScale)
        Text {
            anchors.fill: parent
            anchors.margins: 3 * root.layoutScale
            text: "ALERT"
            color: "#FFFFFF"
            font.family: "DejaVu Sans"
            font.bold: true
            font.pixelSize: 76 * root.layoutScale
            fontSizeMode: Text.Fit
            minimumPixelSize: 10
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            renderType: Text.QtRendering
        }
    }
    component DangerStamp: Rectangle {
        width: root.width * .25
        height: root.height * .165
        color: "transparent"
        border.color: "#090000"
        border.width: Math.max(2, 5 * root.layoutScale)
        Text {
            anchors.fill: parent
            text: "危険"
            color: "#090000"
            font.family: "Noto Sans CJK JP"
            font.weight: Font.Black
            font.pixelSize: 122 * root.layoutScale
            fontSizeMode: Text.Fit
            minimumPixelSize: 10
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            renderType: Text.QtRendering
        }
    }
    Item {
        anchors.fill: parent
        visible: root.dangerPhase
        AlertStamp { objectName: "emergencyAlertTop"; x: root.width * .045; y: root.height * .065 }
        AlertStamp { objectName: "emergencyAlertBottom"; x: root.width * .765; y: root.height * .88 }
        DangerStamp { x: root.width * .375; y: root.height * .12 }
        DangerStamp { x: root.width * .375; y: root.height * .75 }
    }

    // Only two cached cards. No full-screen Canvas redraws or per-frame fonts.
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: parent.height * .35
        color: "#000000"
        visible: root.dangerPhase
        Text {
            id: danger
            objectName: "emergencyDangerText"
            anchors.centerIn: parent
            width: parent.width * .94
            height: parent.height * 1.06
            text: "DANGER"
            color: root.color
            font.family: "DejaVu Sans"
            font.bold: true
            font.pixelSize: 450 * root.layoutScale
            fontSizeMode: Text.Fit
            minimumPixelSize: 16
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            renderType: Text.QtRendering
            layer.enabled: true
            layer.textureSize: Qt.size(Math.ceil(width * 1.5), Math.ceil(height * 1.5))
            // Widen the condensed face to match the wide alarm lettering.
            transform: Scale { origin.x: danger.width / 2; origin.y: danger.height / 2; xScale: danger.width * .98 / Math.max(1, danger.contentWidth); yScale: 1.2 }
        }
    }
    Rectangle {
        anchors.centerIn: parent
        width: parent.width * .83
        height: parent.height * .25
        color: "transparent"
        border.color: "#090000"
        border.width: Math.max(2, 6 * root.layoutScale)
        visible: !root.dangerPhase
        Text {
            id: error
            objectName: "emergencyPrimaryError"
            anchors.centerIn: parent
            width: parent.width * .96
            height: parent.height * .84
            text: "ERROR"
            color: "#090000"
            font.family: "DejaVu Sans"
            font.weight: Font.Light
            font.pixelSize: 250 * root.layoutScale
            fontSizeMode: Text.Fit
            minimumPixelSize: 16
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            renderType: Text.QtRendering
            layer.enabled: true
            layer.textureSize: Qt.size(Math.ceil(width * 1.5), Math.ceil(height * 1.5))
            transform: Scale { origin.x: error.width / 2; origin.y: error.height / 2; xScale: error.width * .96 / Math.max(1, error.contentWidth); yScale: .82 }
        }
    }
    // A faint static mask adds the CRT texture without flickering the whole screen.
    CrtOverlay { anchors.fill: parent; opacity: .035 }
    Rectangle {
        width: parent.width
        height: Math.max(1, root.layoutScale)
        y: parent.height * ((root.elapsedMs % 4100) / 4100)
        color: "#000000"
        opacity: .12
    }
}
