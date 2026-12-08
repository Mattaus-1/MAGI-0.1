import QtQuick
import QtCore

// SDDM creates a separate QQmlEngine per monitor. A QML singleton alone would
// still be isolated. Exchange only visual events in the greeter's private
// runtime directory; never write an account name or password here.
Item {
    id: root
    objectName: "greeterSync"
    visible: false
    property double seenOpening: 0
    property double seenAuthentication: 0
    readonly property bool socketSession: Qt.application.arguments.indexOf("--socket") >= 0
    readonly property string channel: {
        if (typeof magiSyncChannel !== "undefined") return magiSyncChannel
        var args = Qt.application.arguments
        var socketIndex = args.indexOf("--socket")
        return encodeURIComponent(socketIndex >= 0 ? args[socketIndex + 1] : args.join("|"))
    }
    signal openingAdvanced()
    signal authenticationChanged(bool active)
    Settings {
        id: state
        location: StandardPaths.writableLocation(StandardPaths.RuntimeLocation) + "/projeto-magi-greeter.ini"
        category: "visual/" + root.channel
    }
    Component.onCompleted: {
        state.sync()
        seenOpening = Number(state.value("openingAt", 0))
        seenAuthentication = Number(state.value("authenticationAt", 0))
        // A monitor plugged into this live greeter joins its current visual state.
        // Preview runs ignore old events instead of skipping a new opening.
        if (socketSession) Qt.callLater(function() {
            if (root.seenOpening > 0) root.openingAdvanced()
            if (root.seenAuthentication > 0) root.authenticationChanged(true)
        })
    }
    function advanceOpening() {
        seenOpening = Math.max(Date.now(), Number(state.value("openingAt", 0)) + 1)
        state.setValue("openingAt", seenOpening)
        state.sync()
        openingAdvanced()
    }
    function setAuthentication(active) {
        seenAuthentication = active ? Date.now() : 0
        state.setValue("authenticationAt", seenAuthentication)
        state.sync()
    }
    Timer {
        interval: 80
        repeat: true
        running: true
        onTriggered: {
            // Settings has no cross-instance notifications: explicitly refresh
            // and read event keys rather than binding cached Settings properties.
            state.sync()
            var opening = Number(state.value("openingAt", 0))
            if (opening !== root.seenOpening) {
                root.seenOpening = opening
                if (opening > 0) root.openingAdvanced()
            }
            var authentication = Number(state.value("authenticationAt", 0))
            if (authentication !== root.seenAuthentication) {
                root.seenAuthentication = authentication
                root.authenticationChanged(authentication > 0)
            }
        }
    }
}
