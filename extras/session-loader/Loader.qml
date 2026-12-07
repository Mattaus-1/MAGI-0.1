import QtQuick
Rectangle {
    width: 1920; height: 1080
    color: "#000000"
    property string statusText: "INICIALIZANDO HYPRLAND"
    property real progress: 0
    signal skipRequested()
    focus: true
    Keys.onEscapePressed: skipRequested()
    FontLoader { id: mono; source: "fonts/ShareTechMono-Regular.ttf" }
    FontLoader { id: bold; source: "fonts/SairaCondensed-Bold.ttf" }
    Column {
        anchors.centerIn: parent
        width: Math.min(parent.width * 0.8, 620)
        spacing: 24
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "MAGI // SESSION START"; color: "#ffdf00"; font.family: mono.name; font.pixelSize: 18; font.letterSpacing: 4 }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "HYPRLAND"; color: "#ff0800"; font.family: bold.name; font.pixelSize: 64; font.letterSpacing: 10 }
        Rectangle {
            width: parent.width; height: 4; color: "#331b00"
            Rectangle { width: parent.width * progress; height: parent.height; color: "#ffdf00"; Behavior on width { NumberAnimation { duration: 180 } } }
        }
        Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: statusText; color: "#ffdf00"; font.family: mono.name; font.pixelSize: 16; wrapMode: Text.WordWrap }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "PREPARANDO SUA SESSÃO"; color: "#aa8e00"; font.family: mono.name; font.pixelSize: 12; font.letterSpacing: 3
            SequentialAnimation on opacity { loops: Animation.Infinite; NumberAnimation { to: 0.45; duration: 800 } NumberAnimation { to: 1; duration: 800 } }
        }
    }
    Text { anchors.bottom: parent.bottom; anchors.bottomMargin: 35; anchors.horizontalCenter: parent.horizontalCenter; text: "ESC PARA MOSTRAR O DESKTOP"; color: "#77705b"; font.family: mono.name; font.pixelSize: 11; font.letterSpacing: 2 }
}
