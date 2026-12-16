import QtQuick
import QtQuick.Layouts
import "../"
import "../reusables"

Item {
    id: dashboard
    required property var screenRoot
    readonly property alias passwordInput: passField

    anchors.fill: parent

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

        // Translucent macOS Password Pill with clear focus animation
        Rectangle {
            id: passPillFrame
            Layout.alignment: Qt.AlignHCenter
            width: screenRoot.s(220)
            height: screenRoot.s(36)
            radius: height / 2
            readonly property bool focusedState: passField.hasFocus || passField.activeFocus || (screenRoot.rootLock.locked && !screenRoot.isUnlocking)
            color: focusedState ? Qt.rgba(1, 1, 1, 0.28) : Qt.rgba(1, 1, 1, 0.16)
            border.width: focusedState ? 2 : 1
            border.color: screenRoot.lockUI.failed
                ? "#ff6961"
                : (focusedState ? Qt.rgba(1, 1, 1, 0.85) : Qt.rgba(1, 1, 1, 0.32))
            scale: focusedState ? 1.04 : 1.0

            Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
            Behavior on color { ColorAnimation { duration: 160 } }
            Behavior on border.color { ColorAnimation { duration: 160 } }

            PasswordInput {
                id: passField
                anchors.fill: parent
                lockBoxColor: Qt.rgba(1, 1, 1, 0.42)
                baseColor: "transparent"
                hoverColor: "transparent"
                focusColor: "transparent"
                activeColor: "transparent"
                accentColor: Qt.rgba(1, 1, 1, 0.85)
                textColor: "#ffffff"
                subTextColor: Qt.rgba(1, 1, 1, 0.72)
                errorColor: "#ff6961"
                busyColor: Qt.rgba(1, 1, 1, 0.72)
                cornerRadius: screenRoot.s(18)
                horizontalPadding: screenRoot.s(14)
                fontFamily: ThemeBackend.sfProFont
                fontPixelSize: screenRoot.s(14)
                horizontalAlignment: TextInput.AlignHCenter
                placeholderText: I18n.currentLang === "ru" ? "Введите пароль" : "Enter Password"
                showCaret: true
                enabled: !screenRoot.isPlayingIntro && !screenRoot.isUnlocking
                hasError: screenRoot.lockUI.failed
                isBusy: screenRoot.lockUI.authenticating
                isWidgetVisible: screenRoot.rootLock.locked

                onActiveFocusChanged: {
                    if (!activeFocus && screenRoot.rootLock.locked && !screenRoot.isUnlocking) {
                        Qt.callLater(screenRoot.restoreFocus);
                    }
                }

                onAccepted: (finalText) => {
                    screenRoot.lockUI.submitPassword(finalText);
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

                onCleared: {
                    screenRoot.lockUI.passwordText = "";
                }

                onTextEdited: (newText) => {
                    screenRoot.lockUI.passwordText = newText;
                    if (!screenRoot.inputActive) screenRoot.inputActive = true;
                }
            }
        }

        // Helper / status label below password pill
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: {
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
                passField.triggerShake();
                passField.clear();
                screenRoot.restoreFocus();
            }
        }
    }
}
