import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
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
        anchors.bottomMargin: screenRoot.s(76)
        spacing: screenRoot.s(10)

        transform: Scale {
            origin.x: loginStack.width / 2
            origin.y: loginStack.height / 2
            xScale: screenRoot.isUnlocking ? screenRoot.foldScaleX : 1.0
            yScale: screenRoot.isUnlocking ? screenRoot.foldScaleY : 1.0
        }

        // Circular User Avatar
        Item {
            Layout.alignment: Qt.AlignHCenter
            width: screenRoot.s(48)
            height: screenRoot.s(48)

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: Qt.rgba(1, 1, 1, 0.22)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.35)
                visible: avatarImg.status !== Image.Ready

                Text {
                    anchors.centerIn: parent
                    text: (screenRoot.currentUser || "U").charAt(0).toUpperCase()
                    font.family: ThemeBackend.sfProFont
                    font.pixelSize: screenRoot.s(20)
                    font.weight: Font.DemiBold
                    color: "#ffffff"
                }
            }

            Image {
                id: avatarImg
                anchors.fill: parent
                source: screenRoot.faceIconPath
                fillMode: Image.PreserveAspectCrop
                smooth: true
                mipmap: true
                visible: false
            }

            MultiEffect {
                anchors.fill: avatarImg
                source: avatarImg
                visible: avatarImg.status === Image.Ready
                maskEnabled: true
                maskSource: ShaderEffectSource {
                    sourceItem: Rectangle {
                        width: screenRoot.s(48)
                        height: screenRoot.s(48)
                        radius: width / 2
                    }
                }
            }

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: "transparent"
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.30)
            }
        }

        // Username
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: screenRoot.currentUser
            font.family: ThemeBackend.sfProFont
            font.pixelSize: screenRoot.s(14)
            font.weight: Font.DemiBold
            color: "#ffffff"
            style: Text.Raised
            styleColor: Qt.rgba(0, 0, 0, 0.30)
        }

        // Translucent macOS Password Pill
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: screenRoot.s(8)

            PasswordInput {
                id: passField
                implicitWidth: screenRoot.s(210)
                implicitHeight: screenRoot.s(34)
                lockBoxColor: Qt.rgba(1, 1, 1, 0.34)
                baseColor: Qt.rgba(1, 1, 1, 0.20)
                hoverColor: Qt.rgba(1, 1, 1, 0.24)
                focusColor: Qt.rgba(1, 1, 1, 0.24)
                activeColor: Qt.rgba(1, 1, 1, 0.26)
                accentColor: Qt.rgba(1, 1, 1, 0.50)
                textColor: "#ffffff"
                subTextColor: Qt.rgba(1, 1, 1, 0.68)
                errorColor: "#ff6961"
                busyColor: Qt.rgba(1, 1, 1, 0.72)
                cornerRadius: screenRoot.s(17)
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
            style: Text.Raised
            styleColor: Qt.rgba(0, 0, 0, 0.30)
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
