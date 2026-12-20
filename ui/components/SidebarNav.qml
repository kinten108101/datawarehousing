import QtQuick
import QtQuick.Layouts
import ".."

Rectangle {
    id: root
    implicitWidth: ThemeTokens.sidebarWidth
    color: ThemeTokens.bgSidebar

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: 18
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        anchors.bottomMargin: 14
        spacing: 14

        // Minimal Brand Header
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 6
            spacing: 8

            Rectangle {
                implicitWidth: 10
                implicitHeight: 10
                radius: 5
                color: ThemeTokens.accentWarm
            }
            Text {
                text: DssStore.t("appTitle")
                font.family: ThemeTokens.fontFamily
                font.pixelSize: 15
                font.weight: Font.Bold
                color: ThemeTokens.textSidebar
                Layout.fillWidth: true
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: "#294D40"
        }

        // Primary 4 Views (1-2 words each)
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            NavItem { label: DssStore.t("navAdAnalysis");   routeId: "ad_analysis";   iconChar: "◔" }
            NavItem { label: DssStore.t("navBaseCatalog");  routeId: "base_catalog";  iconChar: "◫" }
            NavItem { label: DssStore.t("navEventCatalog"); routeId: "event_catalog"; iconChar: "◈" }
            NavItem { label: DssStore.t("navSettings");     routeId: "settings";      iconChar: "⚙" }
        }

        Item { Layout.fillHeight: true }

        // Live TiDB & ETL status badge
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: statusRow.implicitHeight + 12
            radius: ThemeTokens.radiusSm
            color: "#11241D"
            border.color: DssStore.backendConnected ? "#2C5043" : "#6B3328"
            border.width: 1

            RowLayout {
                id: statusRow
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: 8
                spacing: 6

                Rectangle {
                    implicitWidth: 8
                    implicitHeight: 8
                    radius: 4
                    color: DssStore.isLoading ? ThemeTokens.warning : (DssStore.backendConnected ? ThemeTokens.positive : ThemeTokens.negative)
                }

                Text {
                    text: DssStore.isLoading
                          ? "Syncing..."
                          : (DssStore.backendConnected ? ("TiDB · " + DssStore.dalatReviewCount) : "Offline")
                    font.family: ThemeTokens.fontFamily
                    font.pixelSize: 10
                    font.weight: Font.Medium
                    color: DssStore.backendConnected ? ThemeTokens.textSidebar : "#F5B7AA"
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Text {
                    text: "↻"
                    font.pixelSize: 13
                    font.weight: Font.Bold
                    color: syncMouse.containsMouse ? ThemeTokens.accentWarm : ThemeTokens.textSidebarMuted
                    MouseArea {
                        id: syncMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: DssStore.runEtlAndReload()
                    }
                }
            }
        }

        // Compact VI | EN switcher
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 32
            radius: ThemeTokens.radiusSm
            color: "#11241D"
            border.color: "#2C5043"
            border.width: 1

            RowLayout {
                anchors.fill: parent
                anchors.margins: 3
                spacing: 3

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 6
                    color: DssStore.lang === "vi" ? ThemeTokens.accentWarm : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "VI"
                        font.family: ThemeTokens.fontFamily
                        font.pixelSize: 11
                        font.weight: DssStore.lang === "vi" ? Font.Bold : Font.Normal
                        color: DssStore.lang === "vi" ? "#FFFFFF" : ThemeTokens.textSidebarMuted
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { DssStore.lang = "vi"; DssStore.dataRevision += 1; }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 6
                    color: DssStore.lang === "en" ? ThemeTokens.accentWarm : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "EN"
                        font.family: ThemeTokens.fontFamily
                        font.pixelSize: 11
                        font.weight: DssStore.lang === "en" ? Font.Bold : Font.Normal
                        color: DssStore.lang === "en" ? "#FFFFFF" : ThemeTokens.textSidebarMuted
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { DssStore.lang = "en"; DssStore.dataRevision += 1; }
                    }
                }
            }
        }
    }

    component NavItem: Rectangle {
        id: navItem
        property string label: ""
        property string routeId: ""
        property string iconChar: "•"
        readonly property bool active: DssStore.activeView === navItem.routeId

        Layout.fillWidth: true
        implicitHeight: 34
        radius: ThemeTokens.radiusSm
        color: navItem.active ? ThemeTokens.bgSidebarActive : (navMouse.containsMouse ? ThemeTokens.bgSidebarHover : "transparent")

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            spacing: 8

            Rectangle {
                implicitWidth: 3
                implicitHeight: 16
                radius: 2
                color: navItem.active ? ThemeTokens.accentWarm : "transparent"
            }

            Text {
                text: navItem.iconChar
                font.pixelSize: 13
                color: navItem.active ? ThemeTokens.accentWarm : ThemeTokens.textSidebarMuted
            }

            Text {
                text: navItem.label
                font.family: ThemeTokens.fontFamily
                font.pixelSize: 13
                font.weight: navItem.active ? Font.DemiBold : Font.Normal
                color: navItem.active ? "#FFFFFF" : ThemeTokens.textSidebar
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
        }

        MouseArea {
            id: navMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: DssStore.activeView = navItem.routeId
        }
    }
}
