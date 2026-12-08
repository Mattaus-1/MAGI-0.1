import QtQuick
import QtQuick.Controls.Basic
import "components"

Rectangle {
    id: root
    color: "#000000"

    readonly property real sf: Math.max(0.5, Math.min(2.25, Math.min(width / 1920, height / 1080)))
    readonly property color gold: "#FF9900"
    readonly property color goldHi: "#FF9900"
    readonly property color goldDim: "#B3FF9900"
    readonly property color goldFaint: "#80CC7700"
    readonly property color goldText: "#FFFF9900"
    readonly property color cyan: "#FF6600"
    readonly property color redC: "#FF6600"
    readonly property color dimC: "#CC7700"

    property string selectedName: ""
    property string selectedSessionName: "SELECIONAR SESSÃO"
    property int sessionIdx: typeof sessionModel !== "undefined" ? sessionModel.lastIndex : 0
    property bool authBusy: false
    property string authMessage: "AGUARDANDO AUTENTICAÇÃO"
    readonly property bool loginVisible: !authBusy && !splash.visible && !(emergencyLoader.item && emergencyLoader.item.visible)
    objectName: "magiTheme"

    FontLoader { id: monoFont; source: "assets/fonts/ShareTechMono-Regular.ttf" }
    FontLoader { id: condBold; source: "assets/fonts/SairaCondensed-Bold.ttf" }
    readonly property string monoName: monoFont.name
    readonly property string condName: condBold.name

    // Resolve the real SDDM session roles, even while the popup is closed.
    Repeater {
        model: typeof sessionModel !== "undefined" ? sessionModel : null
        delegate: Item {
            required property int index
            required property string name
            required property string file
            visible: false
            Component.onCompleted: {
                if (file === "hyprland.desktop") {
                    root.sessionIdx = index
                    root.selectedSessionName = name.toUpperCase()
                } else if (index === root.sessionIdx) {
                    root.selectedSessionName = name.toUpperCase()
                }
            }
        }
    }

    // ---------- SEELE emblem ----------
    SeeleEmblem {
        width: 640 * root.sf
        height: 520 * root.sf
        animationsRunning: root.loginVisible
        x: (root.width - width) / 2
        y: root.height * 0.235
    }

    // ---------- header ----------
    Item {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 46 * root.sf

        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: 1
            color: root.goldFaint
        }

        Row {
            anchors.left: parent.left
            anchors.leftMargin: 30 * root.sf
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12 * root.sf

            Canvas {
                width: 22 * root.sf
                height: 22 * root.sf
                anchors.verticalCenter: parent.verticalCenter
                onPaint: {
                    var ctx = getContext("2d")
                    ctx.reset()
                    ctx.fillStyle = "#FF6600"
                    ctx.beginPath()
                    ctx.moveTo(width * 0.98, height * 0.08)
                    ctx.bezierCurveTo(width * 0.42, height * 0.16, width * 0.16, height * 0.44, width * 0.1, height * 0.98)
                    ctx.bezierCurveTo(width * 0.5, height * 0.85, width * 0.82, height * 0.5, width * 0.98, height * 0.08)
                    ctx.fill()
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "NERV // MAGI SYSTEM v3.31"
                color: root.gold
                font.family: root.monoName
                font.pixelSize: 13 * root.sf
                font.letterSpacing: 1.5 * root.sf
            }
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 30 * root.sf
            anchors.verticalCenter: parent.verticalCenter
            spacing: 18 * root.sf

            Text {

                anchors.verticalCenter: parent.verticalCenter
                text: "TOKYO-3"
                color: root.gold
                font.family: root.monoName
                font.pixelSize: 13 * root.sf
                font.letterSpacing: 1.5 * root.sf
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "第3新東京市 · +9:00 JST"
                color: root.dimC
                font.family: "Noto Serif CJK JP"
                font.pixelSize: 12 * root.sf
            }
        }
    }

    // The last SDDM account is resolved through model roles without exposing a selector.
    Repeater {
        model: typeof userModel !== "undefined" ? userModel : null
        delegate: Item {
            required property string name
            visible: false
            Component.onCompleted: {
                if (name === userModel.lastUser || root.selectedName.length === 0)
                    root.selectedName = name
            }
        }
    }

    // ---------- minimal authentication ----------
    Rectangle {
        id: card
        objectName: "loginCard"
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height * 0.49
        width: 460 * root.sf
        height: 126 * root.sf
        color: "#000000"
        transform: Translate { id: shakeT }
        SequentialAnimation {
            id: shakeAnim
            NumberAnimation { target: shakeT; property: "x"; to: -5; duration: 70 }
            NumberAnimation { target: shakeT; property: "x"; to: 5; duration: 70 }
            NumberAnimation { target: shakeT; property: "x"; to: 0; duration: 100 }
        }
        Text {
            objectName: "passwordLabel"
            x: 10 * root.sf
            y: 12 * root.sf
            text: "PASSWORD"
            color: root.gold
            font.family: root.monoName
            font.pixelSize: 17 * root.sf
            font.letterSpacing: 4 * root.sf
            renderType: Text.NativeRendering
            layer.enabled: true
            style: Text.Outline
            styleColor: "#553300"
        }
        TextField {
            id: pwField
            objectName: "passwordField"
            x: 10 * root.sf
            y: 46 * root.sf
            width: parent.width - 20 * root.sf
            height: 54 * root.sf
            enabled: !root.authBusy
            Accessible.name: "PASSWORD"
            Accessible.description: root.authMessage + ". Pressione Enter para entrar."
            echoMode: TextInput.Password
            passwordCharacter: "•"
            font.family: root.monoName
            font.pixelSize: 20 * root.sf
            color: root.gold
            selectionColor: root.dimC
            selectedTextColor: "#000000"
            leftPadding: 14 * root.sf
            rightPadding: 14 * root.sf
            placeholderText: ""
            cursorDelegate: Rectangle {
                width: Math.max(2, 2 * root.sf)
                color: root.gold
                visible: pwField.cursorVisible
                SequentialAnimation on opacity {
                    loops: Animation.Infinite
                    running: pwField.activeFocus && root.loginVisible
                    NumberAnimation { to: 0.2; duration: 600 }
                    NumberAnimation { to: 1; duration: 600 }
                }
            }
            background: Rectangle {
                color: "#000000"
                border.color: pwField.activeFocus ? root.gold : "#805000"
                Behavior on border.color { ColorAnimation { duration: 180 } }
                border.width: 1
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: -3
                    color: "transparent"
                    border.color: "#26FF9900"
                    visible: pwField.activeFocus
                }
            }
            onAccepted: root.tryLogin()
        }
    }

    // ---------- footer ----------
    Item {
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: 46 * root.sf

        Rectangle {
            anchors.top: parent.top
            width: parent.width
            height: 1
            color: root.goldFaint
        }

        Button {
            id: sessionButton
            objectName: "sessionButton"
            anchors.left: parent.left
            anchors.leftMargin: 30 * root.sf
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(250 * root.sf, sessionLabel.implicitWidth + 28 * root.sf)
            height: 36 * root.sf
            enabled: !root.authBusy
            Accessible.name: "Selecionar sessão"
            contentItem: Text {
                id: sessionLabel
                text: "SESSÃO: " + root.selectedSessionName + "  ▾"
                color: root.gold
                font.family: root.monoName
                font.pixelSize: 15 * root.sf
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
            }
            background: Rectangle {
                color: sessionButton.hovered || sessionButton.visualFocus ? "#331900" : "#000000"
                border.color: sessionButton.visualFocus ? root.gold : root.goldDim
            }
            onClicked: sessionPopup.open()
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 30 * root.sf
            anchors.verticalCenter: parent.verticalCenter
            spacing: 14 * root.sf

            Text {

                anchors.verticalCenter: parent.verticalCenter
                text: "エントリープラグ接続 · MAGI CONSENSUS: 2/3"
                color: root.dimC
                font.family: "Noto Serif CJK JP"
                font.pixelSize: 11 * root.sf
            }

            Repeater {
                model: [
                    { label: "[ REBOOT ]", action: "reboot" },
                    { label: "[ SHUTDOWN ]", action: "powerOff" }
                ]
                delegate: Rectangle {
                    id: pwrBtn
                    required property var modelData
                    width: pwrLabel.implicitWidth + 20 * root.sf
                    height: 28 * root.sf
                    anchors.verticalCenter: parent.verticalCenter
                    color: "transparent"
                    border.color: pwrMouse.containsMouse ? root.redC : root.goldDim
                    border.width: 1

                    Text {

                        id: pwrLabel
                        anchors.centerIn: parent
                        text: pwrBtn.modelData.label
                        color: pwrMouse.containsMouse ? root.redC : root.goldText
                        font.family: root.monoName
                        font.pixelSize: 11 * root.sf
                        font.letterSpacing: 1 * root.sf
                    }

                    MouseArea {
                        id: pwrMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (pwrBtn.modelData.action === "reboot") sddm.reboot()
                            else sddm.powerOff()
                        }
                    }
                }
            }
        }
    }

    Popup {
        id: sessionPopup
        objectName: "sessionPopup"
        focus: true
        onClosed: if (!splash.visible) pwField.forceActiveFocus()
        x: 30 * root.sf
        y: root.height - height - 50 * root.sf
        width: 340 * root.sf
        height: Math.min(sessionList.contentHeight + 8, 220 * root.sf)
        padding: 1
        background: Rectangle {
            color: "#000000"
            border.color: root.goldDim
            border.width: 1
        }

        ListView {
            id: sessionList
            anchors.fill: parent
            clip: true
            model: typeof sessionModel !== "undefined" ? sessionModel : null

            delegate: ItemDelegate {
                id: sessionEntry
                objectName: "sessionEntry" + index
                required property int index
                required property string name
                width: sessionList.width
                height: 40 * root.sf
                highlighted: root.sessionIdx === index

                contentItem: Text {
                    text: sessionEntry.name
                    color: sessionIdx === sessionEntry.index ? root.gold : root.dimC
                    font.family: root.monoName
                    font.pixelSize: 12 * root.sf
                    font.letterSpacing: 1 * root.sf
                    verticalAlignment: Text.AlignVCenter
                    leftPadding: 12 * root.sf
                }

                background: Rectangle {
                    color: sessionEntry.hovered ? "#26FF9900" : "transparent"
                }

                onClicked: {
                    sessionIdx = index
                    root.selectedSessionName = sessionEntry.name.toUpperCase()
                    sessionPopup.close()
                }
            }

            currentIndex: root.sessionIdx
        }
    }

    CrtOverlay { anchors.fill: parent; z: 150 }

    // The greeter covers authentication; the user-session loader takes over
    // once SDDM starts Hyprland. Desktop processes never run as the sddm user.
    Loader {
        id: authRecovery
        anchors.fill: parent
        z: 140
        active: root.authBusy
        sourceComponent: SessionRecovery {
            objectName: "authenticationRecovery"
            allowSkip: false
            progress: 0.03
            statusText: "AUTENTICANDO · AGUARDANDO SDDM"
        }
    }

    // ---------- overlays ----------
    Loader {
        id: emergencyLoader
        active: false
        anchors.fill: parent
        z: 90
        sourceComponent: EmergencyOverlay {
            scaleF: root.sf
            onDismissed: {
                pwField.forceActiveFocus()
                Qt.callLater(function() {
                    if (emergencyLoader.item && !emergencyLoader.item.visible)
                        emergencyLoader.active = false
                })
            }
        }
        onLoaded: item.show()
    }
    function showEmergency() {
        if (emergencyLoader.active && emergencyLoader.item) emergencyLoader.item.show()
        else emergencyLoader.active = true
    }

    Rectangle { id: flashRed; anchors.fill: parent; color: "#40FF6600"; opacity: 0; z: 80 }
    Rectangle { id: flashGold; anchors.fill: parent; color: "#40FF9900"; opacity: 0; z: 80 }
    Rectangle { id: flashWhite; anchors.fill: parent; color: "#40FF9900"; opacity: 0; z: 80 }

    Item {
        id: stampBox
        z: 95
        anchors.centerIn: parent
        rotation: -5
        opacity: 0
        visible: false

        Rectangle {
            width: stampText.implicitWidth + 68 * root.sf
            height: stampText.implicitHeight + 24 * root.sf
            color: "#bf000000"
            border.color: stampText.color
            border.width: 3
        }
        Rectangle {
            width: stampText.implicitWidth + 56 * root.sf
            height: stampText.implicitHeight + 12 * root.sf
            anchors.centerIn: parent
            color: "transparent"
            border.color: stampText.color
            border.width: 1
        }
        Text {
            id: stampText
            anchors.centerIn: parent
            color: root.gold
            text: ""
            font.family: "Noto Serif CJK JP"
            font.weight: Font.Black
            font.pixelSize: 40 * root.sf
            font.letterSpacing: 8 * root.sf
        }

        SequentialAnimation {
            id: stampAnim
            ParallelAnimation {
                NumberAnimation { target: stampBox; property: "opacity"; to: 1; duration: 150 }
                NumberAnimation { target: stampBox; property: "scale"; from: 1.3; to: 1; duration: 150; easing.type: Easing.OutBack }
            }
            PauseAnimation { duration: 1200 }
            NumberAnimation { target: stampBox; property: "opacity"; to: 0; duration: 350 }
            ScriptAction { script: stampBox.visible = false }
        }
    }

    function showStamp(text, ok) {
        stampText.text = text
        stampText.color = ok ? root.gold : root.redC
        stampBox.scale = 1.3
        stampBox.opacity = 0
        stampBox.visible = true
        stampAnim.restart()
    }

    function doFlash(which) {
        var r = which === "red" ? flashRed : which === "gold" ? flashGold : flashWhite
        flashSeq.target = r
        flashSeq.restart()
    }

    SequentialAnimation {
        id: flashSeq
        property var target: flashRed
        alwaysRunToEnd: true
        NumberAnimation { target: flashSeq.target; property: "opacity"; from: 1; to: 0; duration: 600 }
    }

    GreeterSync {
        id: greeterSync
        onOpeningAdvanced: splash.dismiss()
        onAuthenticationChanged: function(active) { root.authBusy = active }
    }

    // ---------- splash ----------
    SplashCard {
        id: splash
        z: 130
        visible: true
        onAdvanceRequested: greeterSync.advanceOpening()
        onDismissed: pwField.forceActiveFocus()
    }

    // ---------- logic ----------
    function tryLogin() {
        if (authBusy) return
        if (selectedName.length === 0) {
            authMessage = "SELECIONE UMA IDENTIFICAÇÃO"
            return
        }
        if (sessionIdx < 0) {
            authMessage = "SELECIONE UMA SESSÃO"
            sessionPopup.open()
            return
        }
        if (pwField.text.length === 0) {
            authMessage = "DIGITE SUA SENHA PARA CONTINUAR"
            shakeAnim.restart()
            return
        }
        authBusy = true
        greeterSync.setAuthentication(true)
        authMessage = "AUTENTICANDO..."
        sddm.login(selectedName, pwField.text, sessionIdx)
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            greeterSync.setAuthentication(false)
            authBusy = false
            pwField.text = ""
            authMessage = "ACESSO NEGADO · TENTE NOVAMENTE"
            showEmergency()
            shakeAnim.restart()
        }
        function onLoginSucceeded() {
            greeterSync.setAuthentication(false)
            pwField.text = ""
            authMessage = "ACESSO AUTORIZADO"
            if (authRecovery.item) {
                authRecovery.item.progress = 0.06
                authRecovery.item.statusText = "ACESSO AUTORIZADO · INICIANDO HYPRLAND"
            }
        }
    }

    Timer {
        interval: 600
        running: true
        onTriggered: if (!splash.visible) pwField.forceActiveFocus()
    }
}
