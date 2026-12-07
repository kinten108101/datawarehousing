pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."

ScrollView {
    id: root
    clip: true
    contentWidth: availableWidth

    function themeNameByKey(k) {
        for (var i = 0; i < DssStore.themes.length; i++) {
            if (DssStore.themes[i].key === k) return DssStore.themeDisplayName(DssStore.themes[i]);
        }
        return k;
    }

    ColumnLayout {
        width: root.availableWidth
        spacing: 0

        ColumnLayout {
            Layout.fillWidth: true
            Layout.margins: 20
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: DssStore.t("navEventCatalog")
                    font.family: ThemeTokens.fontFamily
                    font.pixelSize: 18
                    font.weight: Font.Bold
                    color: ThemeTokens.textPrimary
                    Layout.fillWidth: true
                }
                Button {
                    text: DssStore.t("addEvent")
                    onClicked: addEvCard.visible = !addEvCard.visible
                }
            }

            Rectangle {
                id: addEvCard
                visible: false
                Layout.fillWidth: true
                implicitHeight: addEvCol.implicitHeight + 20
                radius: ThemeTokens.radiusMd
                color: ThemeTokens.bgCard
                border.color: ThemeTokens.borderSubtle

                ColumnLayout {
                    id: addEvCol
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        TextField { id: evNameField; placeholderText: DssStore.t("eventName"); Layout.fillWidth: true }
                        TextField { id: evRangeField; placeholderText: "12.01 - 12.22"; text: "12.01 - 12.22"; Layout.preferredWidth: 130 }
                        Button {
                            text: DssStore.t("addEvent")
                            enabled: evNameField.text.trim().length > 0
                            onClicked: {
                                DssStore.addEvent(evNameField.text.trim(), evNameField.text.trim(), evRangeField.text.trim(), 0.15, "cloud_glamping");
                                evNameField.text = "";
                                addEvCard.visible = false;
                            }
                        }
                    }
                }
            }

            Repeater {
                model: DssStore.events
                delegate: Rectangle {
                    id: evRow
                    required property int index
                    required property var modelData

                    Layout.fillWidth: true
                    implicitHeight: 50
                    radius: ThemeTokens.radiusSm
                    color: ThemeTokens.bgCard
                    border.color: ThemeTokens.borderSubtle

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 12

                        Text {
                            text: DssStore.lang === "en" ? evRow.modelData.nameEn : evRow.modelData.nameVi
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            color: ThemeTokens.textPrimary
                            Layout.fillWidth: true
                        }

                        Text {
                            text: root.themeNameByKey(evRow.modelData.themeKey)
                            font.pixelSize: 11
                            color: ThemeTokens.textSecondary
                            Layout.preferredWidth: 160
                        }

                        Rectangle {
                            implicitWidth: 105
                            implicitHeight: 24
                            radius: 4
                            color: ThemeTokens.bgPanel
                            Text {
                                anchors.centerIn: parent
                                text: evRow.modelData.dateRange
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                color: ThemeTokens.textPrimary
                            }
                        }

                        Text {
                            text: "+" + Math.round(evRow.modelData.boost * 100) + "%"
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: ThemeTokens.positive
                            Layout.preferredWidth: 48
                        }

                        Rectangle {
                            implicitWidth: 70
                            implicitHeight: 24
                            radius: 12
                            color: evRow.modelData.enabled ? ThemeTokens.accentPrimary : ThemeTokens.bgPanel
                            Text {
                                anchors.centerIn: parent
                                text: evRow.modelData.enabled ? DssStore.t("active") : DssStore.t("paused")
                                font.pixelSize: 10
                                font.weight: Font.Bold
                                color: evRow.modelData.enabled ? "#FFFFFF" : ThemeTokens.textSecondary
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: DssStore.toggleEventEnabled(evRow.index)
                            }
                        }
                    }
                }
            }
        }
    }
}
