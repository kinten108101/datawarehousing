import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."

ScrollView {
    id: root
    clip: true
    contentWidth: availableWidth

    ColumnLayout {
        width: root.availableWidth
        spacing: 0

        ColumnLayout {
            Layout.fillWidth: true
            Layout.margins: 20
            spacing: 12

            // Compact Header
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: DssStore.t("navBaseCatalog")
                    font.family: ThemeTokens.fontFamily
                    font.pixelSize: 18
                    font.weight: Font.Bold
                    color: ThemeTokens.textPrimary
                    Layout.fillWidth: true
                }
                Button {
                    text: DssStore.t("addTheme")
                    onClicked: addCard.visible = !addCard.visible
                }
            }

            // Inline Add Theme
            Rectangle {
                id: addCard
                visible: false
                Layout.fillWidth: true
                implicitHeight: addCol.implicitHeight + 20
                radius: ThemeTokens.radiusMd
                color: ThemeTokens.bgCard
                border.color: ThemeTokens.borderSubtle

                ColumnLayout {
                    id: addCol
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        TextField { id: newNameField; placeholderText: DssStore.t("themeName"); Layout.fillWidth: true }
                        TextField { id: newKwField;   placeholderText: DssStore.t("keywords");  Layout.fillWidth: true }
                        ComboBox {
                            id: newSegCombo
                            Layout.preferredWidth: 150
                            model: [
                                { id: "teenagers", label: DssStore.t("segTeenagers") },
                                { id: "adults",    label: DssStore.t("segAdults") },
                                { id: "families",  label: DssStore.t("segFamilies") }
                            ]
                            textRole: "label"
                            valueRole: "id"
                        }
                        CheckBox { id: newOutdoorChk; text: DssStore.t("outdoor"); checked: true }
                        Button {
                            text: DssStore.t("addTheme")
                            enabled: newNameField.text.trim().length > 0
                            onClicked: {
                                DssStore.addBaseTheme(
                                    newNameField.text.trim(),
                                    newNameField.text.trim(),
                                    newKwField.text.trim(),
                                    newSegCombo.currentValue,
                                    newOutdoorChk.checked,
                                    newOutdoorChk.checked ? 0.70 : 0.20
                                );
                                newNameField.text = "";
                                newKwField.text = "";
                                addCard.visible = false;
                            }
                        }
                    }
                }
            }

            // Table Header
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 32
                radius: ThemeTokens.radiusSm
                color: ThemeTokens.bgPanel
                border.color: ThemeTokens.borderSubtle

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 10
                    Text { text: DssStore.t("themeName"); font.bold: true; font.pixelSize: 11; color: ThemeTokens.textSecondary; Layout.preferredWidth: 170 }
                    Text { text: DssStore.t("keywords");  font.bold: true; font.pixelSize: 11; color: ThemeTokens.textSecondary; Layout.fillWidth: true }
                    Text { text: DssStore.t("segment");   font.bold: true; font.pixelSize: 11; color: ThemeTokens.textSecondary; Layout.preferredWidth: 110 }
                    Text { text: DssStore.t("rainSens");  font.bold: true; font.pixelSize: 11; color: ThemeTokens.textSecondary; Layout.preferredWidth: 70 }
                    Text { text: DssStore.t("status");    font.bold: true; font.pixelSize: 11; color: ThemeTokens.textSecondary; Layout.preferredWidth: 70 }
                }
            }

            Repeater {
                model: DssStore.themes
                delegate: Rectangle {
                    id: thRow
                    required property int index
                    required property var modelData

                    Layout.fillWidth: true
                    implicitHeight: 46
                    radius: ThemeTokens.radiusSm
                    color: ThemeTokens.bgCard
                    border.color: ThemeTokens.borderSubtle

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 10

                        RowLayout {
                            Layout.preferredWidth: 170
                            spacing: 8
                            Rectangle {
                                implicitWidth: 10; implicitHeight: 10; radius: 5
                                color: ThemeTokens.themeColors[thRow.index % ThemeTokens.themeColors.length]
                            }
                            Text {
                                text: DssStore.themeDisplayName(thRow.modelData)
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                color: ThemeTokens.textPrimary
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }

                        Text {
                            text: thRow.modelData.keywords
                            font.pixelSize: 11
                            color: ThemeTokens.textSecondary
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        Text {
                            text: (thRow.modelData.isOutdoor ? "☀ " : "🏠 ") + DssStore.themeSegmentName(thRow.modelData)
                            font.pixelSize: 11
                            color: ThemeTokens.textPrimary
                            Layout.preferredWidth: 110
                        }

                        Text {
                            text: Math.round(thRow.modelData.rainSensitivity * 100) + "%"
                            font.pixelSize: 11
                            color: ThemeTokens.textSecondary
                            Layout.preferredWidth: 70
                        }

                        Rectangle {
                            Layout.preferredWidth: 70
                            implicitHeight: 24
                            radius: 12
                            color: thRow.modelData.active ? ThemeTokens.accentPrimary : ThemeTokens.bgPanel
                            Text {
                                anchors.centerIn: parent
                                text: thRow.modelData.active ? DssStore.t("active") : DssStore.t("paused")
                                font.pixelSize: 10
                                font.weight: Font.Bold
                                color: thRow.modelData.active ? "#FFFFFF" : ThemeTokens.textSecondary
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: DssStore.toggleThemeActive(thRow.index)
                            }
                        }
                    }
                }
            }
        }
    }
}
