import QtQuick
import QtQuick.Layouts
import "."
import "components"
import "views"

Window {
    id: mainWindow
    width: 1280
    height: 880
    minimumWidth: 1020
    minimumHeight: 740
    visible: true
    flags: Qt.Window | Qt.FramelessWindowHint
    title: DssStore.t("appTitle")
    color: ThemeTokens.bgApp

    function viewIndex(routeId) {
        if (routeId === "ad_analysis") return 0;
        if (routeId === "base_catalog") return 1;
        if (routeId === "event_catalog") return 2;
        if (routeId === "settings") return 3;
        return 0;
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        SidebarNav {
            Layout.preferredWidth: ThemeTokens.sidebarWidth
            Layout.minimumWidth: ThemeTokens.sidebarWidth
            Layout.fillHeight: true
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            // Top window drag & control strip
            Item {
                Layout.fillWidth: true
                implicitHeight: 30

                DragHandler {
                    onActiveChanged: if (active) mainWindow.startSystemMove()
                }

                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    Rectangle {
                        width: 28; height: 24; radius: 5
                        color: minMouse.containsMouse ? ThemeTokens.bgPanel : "transparent"
                        Text { anchors.centerIn: parent; text: "—"; font.pixelSize: 12; color: ThemeTokens.textPrimary }
                        MouseArea { id: minMouse; anchors.fill: parent; hoverEnabled: true; onClicked: mainWindow.showMinimized() }
                    }

                    Rectangle {
                        width: 28; height: 24; radius: 5
                        color: maxMouse.containsMouse ? ThemeTokens.bgPanel : "transparent"
                        Text { anchors.centerIn: parent; text: "□"; font.pixelSize: 13; color: ThemeTokens.textPrimary }
                        MouseArea {
                            id: maxMouse; anchors.fill: parent; hoverEnabled: true
                            onClicked: {
                                if (mainWindow.visibility === Window.Maximized) mainWindow.showNormal();
                                else mainWindow.showMaximized();
                            }
                        }
                    }

                    Rectangle {
                        width: 28; height: 24; radius: 5
                        color: closeMouse.containsMouse ? ThemeTokens.negativeSoft : "transparent"
                        Text {
                            anchors.centerIn: parent; text: "✕"; font.pixelSize: 12
                            color: closeMouse.containsMouse ? ThemeTokens.negative : ThemeTokens.textPrimary
                        }
                        MouseArea { id: closeMouse; anchors.fill: parent; hoverEnabled: true; onClicked: mainWindow.close() }
                    }
                }
            }

            StackLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: mainWindow.viewIndex(DssStore.activeView)

                AdThemeAnalysisView { }
                DanhMucCoSoView { }
                DanhMucSuKienView { }
                SettingsView { }
            }
        }
    }

    // Step 5: Report & Feedback Modal overlay
    CampaignBriefModal { }
}
