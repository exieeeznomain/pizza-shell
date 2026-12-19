import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import SddmComponents 2.0

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: "#0b0c10"

    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property int userIndex: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
    property string errorText: ""
    property bool loggingIn: false

    function currentUserName() {
        var name = userModel.data(userModel.index(root.userIndex, 0), Qt.UserRole + 1);
        return (name && String(name).trim() !== "") ? String(name) : (userModel.lastUser || "");
    }

    function submitLogin() {
        if (root.loggingIn) return;
        var u = root.currentUserName();
        if (u === "" || passwordField.text.length === 0) return;
        root.loggingIn = true;
        root.errorText = "";
        sddm.login(u, passwordField.text, root.sessionIndex);
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.loggingIn = false;
            root.errorText = "Неверный пароль";
            passwordField.text = "";
            passwordField.forceActiveFocus();
        }
        function onLoginSucceeded() {
            root.loggingIn = false;
            root.errorText = "";
        }
    }

    Image {
        anchors.fill: parent
        source: config.background || "bg.jpg"
        fillMode: Image.PreserveAspectCrop
        smooth: true
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#28000000" }
            GradientStop { position: 0.5; color: "#14000000" }
            GradientStop { position: 1.0; color: "#58000000" }
        }
    }

    // Top-right session selector
    Row {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: 24
        spacing: 10

        Rectangle {
            height: 30
            width: sessionLabel.implicitWidth + 24
            radius: 15
            color: "#38ffffff"
            border.width: 1
            border.color: "#44ffffff"

            Text {
                id: sessionLabel
                anchors.centerIn: parent
                text: sessionModel.data(sessionModel.index(root.sessionIndex, 0), Qt.DisplayRole) || "Wayland"
                color: "#f5f5f7"
                font.family: config.font || "SF Pro Display"
                font.pixelSize: 12
                font.weight: Font.Medium
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (sessionModel.rowCount() > 0) {
                        root.sessionIndex = (root.sessionIndex + 1) % sessionModel.rowCount();
                    }
                }
            }
        }
    }

    // Top-center macOS clock
    Column {
        anchors.top: parent.top
        anchors.topMargin: Math.round(parent.height * 0.11)
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 2

        Text {
            id: dateText
            anchors.horizontalCenter: parent.horizontalCenter
            color: "#e6ffffff"
            font.family: config.font || "SF Pro Display"
            font.pixelSize: 22
            font.weight: Font.DemiBold
            text: Qt.formatDate(new Date(), "dddd, d MMMM")
        }

        Text {
            id: timeText
            anchors.horizontalCenter: parent.horizontalCenter
            color: "#d4ffffff"
            font.family: config.font || "SF Pro Display"
            font.pixelSize: 96
            font.weight: Font.Bold
            text: Qt.formatTime(new Date(), "HH:mm")
        }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: {
            var now = new Date();
            dateText.text = Qt.formatDate(now, "dddd, d MMMM");
            timeText.text = Qt.formatTime(now, "HH:mm");
        }
    }

    // Bottom-center user + password prompt
    Column {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Math.round(parent.height * 0.11)
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 12

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 68
            height: 68
            radius: 34
            color: "#33ffffff"
            border.width: 1
            border.color: "#55ffffff"

            Text {
                anchors.centerIn: parent
                text: (userModel.data(userModel.index(root.userIndex, 0), Qt.DisplayRole) || "U").slice(0, 1).toUpperCase()
                color: "#ffffff"
                font.family: config.font || "SF Pro Display"
                font.pixelSize: 26
                font.weight: Font.Bold
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: userModel.data(userModel.index(root.userIndex, 0), Qt.DisplayRole) || "User"
            color: "#ffffff"
            font.family: config.font || "SF Pro Display"
            font.pixelSize: 16
            font.weight: Font.SemiBold
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 240
            height: 36
            radius: 18
            color: "#38ffffff"
            border.width: 1
            border.color: passwordField.activeFocus ? "#88ffffff" : "#44ffffff"

            TextInput {
                id: passwordField
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 36
                verticalAlignment: TextInput.AlignVCenter
                echoMode: TextInput.Password
                passwordCharacter: "•"
                color: "#ffffff"
                font.family: config.font || "SF Pro Display"
                font.pixelSize: 14
                focus: true
                enabled: !root.loggingIn
                onTextChanged: if (text.length > 0 && root.errorText !== "") root.errorText = ""
                Keys.onReturnPressed: root.submitLogin()
                Keys.onEnterPressed: root.submitLogin()

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Введите пароль"
                    color: "#99ffffff"
                    font.family: config.font || "SF Pro Display"
                    font.pixelSize: 13
                    visible: passwordField.text.length === 0
                }
            }

            Rectangle {
                anchors.right: parent.right
                anchors.rightMargin: 5
                anchors.verticalCenter: parent.verticalCenter
                width: 26
                height: 26
                radius: 13
                color: "#44ffffff"

                Text {
                    anchors.centerIn: parent
                    text: "→"
                    color: "#ffffff"
                    font.pixelSize: 14
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.submitLogin()
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.errorText
            color: "#ffb4a8"
            font.family: config.font || "SF Pro Display"
            font.pixelSize: 12
            visible: root.errorText !== ""
        }
    }

    // Bottom-right power controls
    Row {
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        anchors.margins: 24
        spacing: 10

        Repeater {
            model: [
                { label: "Сон", act: "suspend", enabled: sddm.canSuspend },
                { label: "Перезагрузка", act: "reboot", enabled: sddm.canReboot },
                { label: "Выключить", act: "poweroff", enabled: sddm.canPowerOff }
            ]
            delegate: Rectangle {
                required property var modelData
                visible: modelData.enabled
                height: 28
                width: pLabel.implicitWidth + 20
                radius: 14
                color: pMa.containsMouse ? "#44ffffff" : "#26ffffff"

                Text {
                    id: pLabel
                    anchors.centerIn: parent
                    text: modelData.label
                    color: "#f5f5f7"
                    font.family: config.font || "SF Pro Display"
                    font.pixelSize: 11
                }

                MouseArea {
                    id: pMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (modelData.act === "suspend") sddm.suspend();
                        else if (modelData.act === "reboot") sddm.reboot();
                        else if (modelData.act === "poweroff") sddm.powerOff();
                    }
                }
            }
        }
    }

    Component.onCompleted: passwordField.forceActiveFocus()
}
