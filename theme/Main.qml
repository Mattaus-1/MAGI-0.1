import QtQuick
import QtQuick.Controls.Basic
import "components"

Rectangle {
    id: root
    color: "#000000"

    readonly property real sf: Math.max(0.5, Math.min(2.25, Math.min(width / 1920, height / 1080)))
    readonly property color gold: "#ffdf00"
    readonly property color goldHi: "#ffe42b"
    readonly property color goldDim: "#b3ffdf00"
    readonly property color goldFaint: "#80ffdf00"
    readonly property color goldText: "#ffffdf00"
    readonly property color cyan: "#38a8ff"
    readonly property color redC: "#ff0000"
    readonly property color dimC: "#c4b352"

    property string selectedName: ""
    property string selectedSessionName: "SELECIONAR SESSÃO"
    property int sessionIdx: typeof sessionModel !== "undefined" ? sessionModel.lastIndex : 0
    property bool authBusy: false
    property string authMessage: "AGUARDANDO AUTENTICAÇÃO"
    readonly property bool loginVisible: !splash.visible && !(emergencyLoader.item && emergencyLoader.item.visible)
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

    // ---------- terminal side panels ----------
    BlackArchCode {
        anchors.left: parent.left
        anchors.leftMargin: 32 * root.sf
        y: root.height * 0.39
        scaleF: root.sf
        fontFamily: root.monoName
        animationsRunning: root.loginVisible && !root.authBusy
    }
    WorldGlobe {
        anchors.right: parent.right
        anchors.rightMargin: 32 * root.sf
        y: root.height * 0.39
        scaleF: root.sf
        accentColor: root.gold
        fontFamily: root.monoName
        animationsRunning: root.loginVisible && !root.authBusy
    }

    // ---------- SEELE emblem ----------
    SeeleEmblem {
        width: 600 * root.sf
        height: 550 * root.sf
        x: (root.width - width) / 2
        y: root.height * 0.265
    }

    Column {
        x: root.width - 120 * root.sf
        y: root.height * 0.295
        spacing: 22 * root.sf
        Repeater {
            model: 2
            Rectangle { width: 62 * root.sf; height: 10 * root.sf; color: root.gold }
        }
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
                    ctx.fillStyle = "#ff0000"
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

    // ---------- left stack ----------
    MagiStack {
        animationsRunning: root.loginVisible && !root.authBusy
        anchors.top: parent.top
        anchors.topMargin: 70 * root.sf
        anchors.left: parent.left
        anchors.leftMargin: 32 * root.sf
        scaleF: root.sf
    }

    // ---------- right boot log ----------
    BootLog {
        animationsRunning: root.loginVisible
        anchors.top: parent.top
        anchors.topMargin: 70 * root.sf
        anchors.right: parent.right
        anchors.rightMargin: 32 * root.sf
        scaleF: root.sf
    }

    // ---------- micro readouts ----------
    Text {
        anchors.left: parent.left
        anchors.leftMargin: 32 * root.sf
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 52 * root.sf
        text: "POSITION ANGLE :: 041.7   ORDER CORRECTION :: 0.02"
        color: root.goldText
        font.family: root.monoName
        font.pixelSize: 11 * root.sf
        font.letterSpacing: 1 * root.sf
    }
    Text {
        anchors.right: parent.right
        anchors.rightMargin: 32 * root.sf
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 52 * root.sf
        text: "PATTERN ANALYSIS :: BLUE   A.T. FIELD :: ACTIVE"
        color: root.goldText
        font.family: root.monoName
        font.pixelSize: 11 * root.sf
        font.letterSpacing: 1 * root.sf
    }

    // ---------- center zone ----------
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height * 0.455
        spacing: 0

        Rectangle {
            id: card
            objectName: "loginCard"
            anchors.horizontalCenter: parent.horizontalCenter
            width: 520 * root.sf
            height: cardInner.height
            color: "#000000"
            border.color: root.goldDim
            border.width: 1

            transform: Translate { id: shakeT }
            SequentialAnimation {
                id: shakeAnim
                NumberAnimation { target: shakeT; property: "x"; to: -9; duration: 60 }
                NumberAnimation { target: shakeT; property: "x"; to: 8; duration: 60 }
                NumberAnimation { target: shakeT; property: "x"; to: -7; duration: 60 }
                NumberAnimation { target: shakeT; property: "x"; to: 6; duration: 60 }
                NumberAnimation { target: shakeT; property: "x"; to: -4; duration: 60 }
                NumberAnimation { target: shakeT; property: "x"; to: 2; duration: 60 }
                NumberAnimation { target: shakeT; property: "x"; to: 0; duration: 40 }
            }

            Column {
                id: cardInner
                anchors.top: parent.top
                width: parent.width

                Column {
                    width: parent.width
                    leftPadding: 30 * root.sf
                    rightPadding: 30 * root.sf
                    topPadding: 22 * root.sf
                    bottomPadding: 20 * root.sf
                    spacing: 12 * root.sf

                    Row {
                        spacing: 10 * root.sf
                        Text {
                            text: "IDENTIFICAÇÃO"
                            color: root.dimC
                            font.family: root.monoName
                            font.pixelSize: 14 * root.sf
                            font.letterSpacing: 1.5 * root.sf
                        }
                        Text {
                            anchors.baseline: parent.children[0].baseline
                            text: "人事ファイル"
                            color: root.goldText
                            font.family: "Noto Serif CJK JP"
                            font.weight: Font.Bold
                            font.pixelSize: 12 * root.sf
                        }
                    }

                    Flickable {
                        id: userList
                        objectName: "userList"
                        property int currentIndex: 0
                        width: parent.width - parent.leftPadding - parent.rightPadding
                        height: 46 * root.sf
                        contentWidth: accountRow.implicitWidth
                        contentHeight: height
                        interactive: contentWidth > width
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        ScrollBar.horizontal: ScrollBar { policy: ScrollBar.AsNeeded }
                        Row {
                            id: accountRow
                            spacing: 8 * root.sf
                            Repeater {
                                model: typeof userModel !== "undefined" ? userModel : null
                                delegate: Button {
                                    id: accountBadge
                                    required property int index
                                    required property string name
                                    objectName: "userBadge" + index
                                    width: 52 * root.sf
                                    height: 44 * root.sf
                                    enabled: !root.authBusy
                                    Accessible.name: "Identificação " + (index + 1)
                                    Component.onCompleted: {
                                        if (name === userModel.lastUser || root.selectedName.length === 0) {
                                            userList.currentIndex = index
                                            root.selectedName = name
                                        }
                                    }
                                    contentItem: Text {
                                        text: ("0" + (accountBadge.index + 1)).slice(-2)
                                        color: "#ffffff"
                                        font.family: root.condName
                                        font.pixelSize: 22 * root.sf
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                    background: Rectangle {
                                        color: userList.currentIndex === accountBadge.index ? root.redC : "#301010"
                                        border.color: accountBadge.visualFocus || accountBadge.hovered || userList.currentIndex === accountBadge.index ? root.gold : "#703020"
                                    }
                                    onClicked: root.selectUser(index, name)
                                }
                            }
                        }
                    }

                    Row {
                        spacing: 10 * root.sf
                        Text {
                            text: "SENHA DE ACESSO"
                            color: root.dimC
                            font.family: root.monoName
                            font.pixelSize: 14 * root.sf
                            font.letterSpacing: 1.5 * root.sf
                        }
                        Text {
                            anchors.baseline: parent.children[0].baseline
                            text: "認証コード"
                            color: root.goldText
                            font.family: "Noto Serif CJK JP"
                            font.weight: Font.Bold
                            font.pixelSize: 12 * root.sf
                        }
                    }

                    TextField {
                        id: pwField
                        objectName: "passwordField"
                        enabled: !root.authBusy
                        Accessible.name: "Senha de acesso"
                        width: parent.width - parent.leftPadding - parent.rightPadding
                        height: 52 * root.sf
                        echoMode: TextInput.Password
                        font.family: root.monoName
                        font.pixelSize: 16 * root.sf
                        color: root.goldHi
                        placeholderText: "Digite sua senha"
                        placeholderTextColor: root.dimC
                        selectionColor: root.goldDim
                        cursorDelegate: Rectangle {
                            width: Math.max(2, 2 * root.sf)
                            color: root.gold
                            visible: pwField.cursorVisible
                            SequentialAnimation on opacity {
                                loops: Animation.Infinite
                                running: pwField.activeFocus && root.loginVisible
                                NumberAnimation { to: 0; duration: 500 }
                                NumberAnimation { to: 1; duration: 500 }
                            }
                        }
                        background: Rectangle {
                            color: "#80000000"
                            border.color: pwField.activeFocus ? root.gold : root.goldDim
                            border.width: 1
                        }
                        onAccepted: tryLogin()
                    }

                    Button {
                        id: authBtn
                        objectName: "authenticateButton"
                        width: parent.width - parent.leftPadding - parent.rightPadding
                        height: 52 * root.sf
                        enabled: !root.authBusy && root.selectedName.length > 0 && root.sessionIdx >= 0
                        Accessible.name: "Entrar na sessão"
                        contentItem: Text {
                            text: root.authBusy ? "[ AUTENTICANDO... ]" : "[ ENTRAR ]"
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            color: authBtn.hovered || authBtn.visualFocus ? "#000000" : root.gold
                            font.family: root.monoName
                            font.pixelSize: 17 * root.sf
                            font.letterSpacing: 3 * root.sf
                        }
                        background: Rectangle {
                            color: authBtn.hovered || authBtn.visualFocus ? root.gold : "#100e00"
                            border.color: root.authBusy ? root.dimC : root.gold
                            border.width: authBtn.visualFocus ? 2 : 1
                        }
                        onClicked: root.tryLogin()
                    }
                    Text {
                        objectName: "authenticationStatus"
                        width: parent.width - parent.leftPadding - parent.rightPadding
                        text: root.authMessage
                        color: root.authBusy ? root.gold : root.dimC
                        font.family: root.monoName
                        font.pixelSize: 12 * root.sf
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                    }
                }
            }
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
                color: sessionButton.hovered || sessionButton.visualFocus ? "#222000" : "#080700"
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
            color: "#f7050504"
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
                    color: sessionEntry.hovered ? "#14ffcc00" : "transparent"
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

    Rectangle { id: flashRed; anchors.fill: parent; color: "#40e10600"; opacity: 0; z: 80 }
    Rectangle { id: flashGold; anchors.fill: parent; color: "#40ffcc00"; opacity: 0; z: 80 }
    Rectangle { id: flashWhite; anchors.fill: parent; color: "#66ffffff"; opacity: 0; z: 80 }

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

    // ---------- splash ----------
    SplashCard {
        id: splash
        z: 130
        visible: true
        onDismissed: pwField.forceActiveFocus()
    }

    // ---------- logic ----------
    function selectUser(idx, accountName) {
        if (authBusy) return
        userList.currentIndex = idx
        selectedName = accountName
        pwField.text = ""
        authMessage = "AGUARDANDO AUTENTICAÇÃO"
        pwField.forceActiveFocus()
    }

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
        authMessage = "AUTENTICANDO..."
        sddm.login(selectedName, pwField.text, sessionIdx)
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            authBusy = false
            pwField.text = ""
            authMessage = "ACESSO NEGADO · TENTE NOVAMENTE"
            showEmergency()
            shakeAnim.restart()
        }
        function onLoginSucceeded() {
            pwField.text = ""
            authMessage = "ACESSO AUTORIZADO"
            doFlash("white")
            showStamp("ACCESS GRANTED · 同期率100%", true)
        }
    }

    Timer {
        interval: 600
        running: true
        onTriggered: if (!splash.visible) pwField.forceActiveFocus()
    }
}
