import QtQuick
import QtQuick.Layouts
import "../"
import "../reusables"

Item {
    id: dashboard
    required property var screenRoot
    readonly property alias passwordInput: passField

    anchors.fill: parent

    SubscriptionGate { target: KeyboardLayout; wanted: screenRoot.rootLock.locked }

    ColumnLayout {
        id: loginStack
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottomMargin: screenRoot.s(92)
        spacing: screenRoot.s(10)

        transform: Scale {
            origin.x: loginStack.width / 2
            origin.y: loginStack.height / 2
            xScale: screenRoot.isUnlocking ? screenRoot.foldScaleX : 1.0
            yScale: screenRoot.isUnlocking ? screenRoot.foldScaleY : 1.0
        }

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: screenRoot.s(54)
            implicitHeight: screenRoot.s(26)
            radius: height / 2
            color: layoutMouse.containsMouse ? "#a0303036" : "#70000000"
            Text {
                anchors.centerIn: parent
                text: KeyboardLayout.fullLayout === "English (US)" ? "US" : KeyboardLayout.layout
                font.family: ThemeBackend.sfProFont
                font.pixelSize: screenRoot.s(12)
                font.bold: true
                color: "white"
            }
            MouseArea {
                id: layoutMouse
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                hoverEnabled: true
                onClicked: {
                    KeyboardLayout.switchNext();
                    screenRoot.restoreFocus();
                }
            }
        }

        Rectangle {
            id: passPillFrame
            Layout.alignment: Qt.AlignHCenter
            width: screenRoot.s(210)
            height: screenRoot.s(34)
            radius: height / 2
            readonly property bool focusedState: passField.activeFocus || (screenRoot.rootLock.locked && !screenRoot.isUnlocking)
            color: focusedState ? Qt.rgba(1, 1, 1, 0.28) : Qt.rgba(1, 1, 1, 0.16)
            border.width: focusedState ? 1.5 : 1
            border.color: screenRoot.lockUI.failed
                ? "#ff6961"
                : (focusedState ? Qt.rgba(1, 1, 1, 0.78) : Qt.rgba(1, 1, 1, 0.32))
            scale: focusedState ? 1.03 : 1.0

            property real shakeX: 0
            transform: Translate { x: passPillFrame.shakeX }

            SequentialAnimation {
                id: shakeAnim
                NumberAnimation { target: passPillFrame; property: "shakeX"; to: -10; duration: 45; easing.type: Easing.InOutQuad }
                NumberAnimation { target: passPillFrame; property: "shakeX"; to: 10; duration: 45; easing.type: Easing.InOutQuad }
                NumberAnimation { target: passPillFrame; property: "shakeX"; to: -8; duration: 45; easing.type: Easing.InOutQuad }
                NumberAnimation { target: passPillFrame; property: "shakeX"; to: 8; duration: 45; easing.type: Easing.InOutQuad }
                NumberAnimation { target: passPillFrame; property: "shakeX"; to: -4; duration: 45; easing.type: Easing.InOutQuad }
                NumberAnimation { target: passPillFrame; property: "shakeX"; to: 0; duration: 45; easing.type: Easing.InOutQuad }
            }

            Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
            Behavior on color { ColorAnimation { duration: 160 } }
            Behavior on border.color { ColorAnimation { duration: 160 } }

            Text {
                anchors.centerIn: parent
                visible: passField.text.length === 0
                text: I18n.currentLang === "ru" ? "Введите пароль" : "Enter Password"
                font.family: ThemeBackend.sfProFont
                font.pixelSize: screenRoot.s(13)
                color: Qt.rgba(1, 1, 1, 0.72)
            }

            TextInput {
                id: passField
                anchors.fill: parent
                anchors.leftMargin: screenRoot.s(16)
                anchors.rightMargin: screenRoot.s(16)
                verticalAlignment: TextInput.AlignVCenter
                horizontalAlignment: TextInput.AlignHCenter
                echoMode: TextInput.Password
                passwordCharacter: "•"
                font.family: ThemeBackend.sfProFont
                font.pixelSize: screenRoot.s(15)
                font.letterSpacing: screenRoot.s(2)
                color: "#ffffff"
                selectionColor: Qt.rgba(1, 1, 1, 0.35)
                cursorVisible: true
                enabled: !screenRoot.isPlayingIntro && !screenRoot.isUnlocking
                focus: true

                function triggerShake() {
                    shakeAnim.restart();
                }

                onActiveFocusChanged: {
                    if (!activeFocus && screenRoot.rootLock.locked && !screenRoot.isUnlocking) {
                        Qt.callLater(screenRoot.restoreFocus);
                    }
                }

                Keys.onPressed: event => {
                    if ((event.isAutoRepeat && event.key !== Qt.Key_Backspace)
                            || event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab)
                        event.accepted = true;
                }
                Keys.onReturnPressed: event => {
                    event.accepted = true;
                    if (!event.isAutoRepeat) screenRoot.lockUI.submitPassword(passField.text);
                }
                Keys.onEnterPressed: event => {
                    event.accepted = true;
                    if (!event.isAutoRepeat) screenRoot.lockUI.submitPassword(passField.text);
                }

                onTextEdited: {
                    screenRoot.lockUI.passwordText = passField.text;
                    if (!screenRoot.inputActive) screenRoot.inputActive = true;
                }

                Component.onCompleted: {
                    passField.text = screenRoot.lockUI.passwordText;
                }

                Connections {
                    target: screenRoot.lockUI
                    function onPasswordTextChanged() {
                        if (passField.text !== screenRoot.lockUI.passwordText) {
                            passField.text = screenRoot.lockUI.passwordText;
                        }
                    }
                }
            }
        }

        // Helper / status label below password pill
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: {
                if (screenRoot.lockUI.lockedOut) return screenRoot.lockUI.statusText;
                if (screenRoot.lockUI.serviceError)
                    return I18n.currentLang === "ru" ? "Ошибка службы входа. Повторите попытку" : "Authentication service error. Try again";
                if (screenRoot.lockUI.failed) {
                    return I18n.currentLang === "ru" ? "Неверный пароль" : "Incorrect password";
                }
                if (screenRoot.lockUI.authenticating) {
                    return I18n.currentLang === "ru" ? "Проверка..." : "Unlocking...";
                }
                return I18n.currentLang === "ru" ? "Нажмите Enter для входа" : "Touch ID or Enter Password";
            }
            font.family: ThemeBackend.sfProFont
            font.pixelSize: screenRoot.s(11)
            color: screenRoot.lockUI.failed ? "#ff8a80" : Qt.rgba(1, 1, 1, 0.78)
        }
    }

    Connections {
        target: screenRoot.lockUI
        function onFailedChanged() {
            if (screenRoot.lockUI.failed) {
                screenRoot.lockUI.passwordText = "";
                passField.triggerShake();
                passField.clear();
                screenRoot.restoreFocus();
            }
        }
    }
}
