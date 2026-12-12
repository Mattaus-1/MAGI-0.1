import QtQuick

Rectangle {
    id: root
    objectName: "openingSplash"
    anchors.fill: parent
    color: "#000000"
    property bool autoAdvanceEnabled: typeof magiOpeningAutoAdvance === "undefined" || magiOpeningAutoAdvance
    property bool advanceSent: false
    readonly property bool forceProcedural: typeof magiProceduralOpening !== "undefined" && magiProceduralOpening
    readonly property bool usingVideo: !forceProcedural && video.status === Loader.Ready && video.item && !video.item.failed
    readonly property bool useFallback: forceProcedural || video.status === Loader.Error || (video.item && video.item.failed)
    readonly property bool mediaReady: usingVideo && video.item.ready
    readonly property int mediaFrameSerial: video.item ? video.item.frameSerial : 0
    readonly property real elapsed: usingVideo ? video.item.position : (fallback.item ? fallback.item.elapsed : 0)
    readonly property int traceTick: Math.floor(elapsed / 33)
    readonly property real fieldPhase: elapsed * .0027
    readonly property bool fieldMode: elapsed % 6400 >= 2900
    readonly property real fieldConvergence: fallback.item ? fallback.item.fieldConvergence : 0
    readonly property real fieldMixing: {
        if (fallback.item) return fallback.item.fieldMixing
        if (!fieldMode) return 0
        var t=(elapsed%6400-2900)/3500
        function smooth(v) { return v*v*(3-2*v) }
        var convergence=smooth(Math.min(1,t/.32))*(1-smooth(Math.min(1,Math.max(0,(t-.72)/.28))))
        return smooth(Math.max(0,Math.min(1,(convergence-.65)/.35)))
    }
    signal advanceRequested()
    signal dismissed()
    function requestAdvance() {
        if (!visible || advanceSent) return
        advanceSent = true
        advanceRequested()
    }
    focus: visible
    Component.onCompleted: Qt.callLater(function() { root.forceActiveFocus() })
    Image {
        anchors.fill: parent
        source: "../assets/opening/poster.jpg"
        fillMode: Image.PreserveAspectFit
        visible: !root.mediaReady && !root.useFallback
        asynchronous: true
    }
    // Loading the module indirectly keeps a missing codec/module from breaking
    // the login theme. The live procedural renderer remains the fallback/export source.
    Loader {
        id: video
        anchors.fill: parent
        active: !root.forceProcedural
        source: "OpeningVideo.qml"
        visible: root.mediaReady
        onLoaded: {
            item.running = Qt.binding(function() { return root.visible && root.opacity > 0 })
            item.looping = Qt.binding(function() { return !root.autoAdvanceEnabled })
            item.finished.connect(root.requestAdvance)
        }
    }
    Loader {
        id: fallback
        anchors.fill: parent
        active: root.useFallback
        source: "ProceduralOpening.qml"
        onLoaded: {
            item.looping = Qt.binding(function() { return !root.autoAdvanceEnabled })
            item.advanceRequested.connect(root.requestAdvance)
            item.finished.connect(root.requestAdvance)
        }
    }
    MouseArea { anchors.fill: parent; onClicked: root.forceActiveFocus() }
    Keys.onPressed: function(event) {
        event.accepted = true
        if (!event.isAutoRepeat) root.requestAdvance()
    }
    function dismiss() {
        if (visible && !dismissAnim.running) {
            advanceSent = true
            dismissAnim.start()
        }
    }
    SequentialAnimation {
        id: dismissAnim
        NumberAnimation { target: root; property: "opacity"; to: 0; duration: 400 }
        ScriptAction { script: {
            root.visible = false
            // Free the decoder and prevent a hidden procedural timer from running.
            video.active = false
            fallback.active = false
            root.dismissed()
        } }
    }
}
