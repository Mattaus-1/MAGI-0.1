import QtQuick
import QtMultimedia

Item {
    id: root
    property bool running: true
    property bool failed: false
    property bool ready: false
    property bool looping: false
    property bool completionSent: false
    signal finished()
    property int frameSerial: 0
    readonly property int position: player.position
    onRunningChanged: Qt.callLater(updatePlayback)
    function updatePlayback() {
        if (running && !failed) player.play()
        else player.stop()
    }
    Component.onCompleted: updatePlayback()
    Component.onDestruction: player.stop()
    MediaPlayer {
        id: player
        source: "../assets/opening/magi-opening.mp4"
        loops: root.looping ? MediaPlayer.Infinite : 1
        videoOutput: output
        onMediaStatusChanged: {
            if (mediaStatus === MediaPlayer.EndOfMedia && !root.looping && !root.completionSent) {
                root.completionSent = true
                root.finished()
            }
        }
        // No AudioOutput and no audio track: the greeter stays silent.
        onErrorOccurred: function(error,errorString) {
            root.failed = true
            console.warn("MAGI opening video unavailable: " + errorString)
            stop()
        }
    }
    VideoOutput {
        id: output
        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectFit
    }
    Connections {
        target: output.videoSink
        function onVideoFrameChanged() {
            if (root.running) {
                root.ready = true
                root.frameSerial++
            }
        }
    }
}
