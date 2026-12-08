import QtQuick

Column {
    id: root
    property string text: ""
    property color stroke: "#FF6600"
    spacing: 28 * scaleF
    property real scaleF: 1.0

    Repeater {
        model: root.text.split("")

        Text {
            required property string modelData
            text: modelData
            color: root.stroke
            style: Text.Normal
            styleColor: root.stroke
            font.family: "Noto Serif CJK JP"
            font.weight: Font.Black
            font.pixelSize: 92 * root.scaleF
        }
    }
}
