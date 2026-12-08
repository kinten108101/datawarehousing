import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."

Item {
    id: root
    visible: DssStore.reportModalOpen
    anchors.fill: parent
    z: 99

    readonly property int rev: DssStore.dataRevision
    property var topList: DssStore.rankedThemesAtCursor().slice(0, 3)
    property var backupObj: DssStore.backupRecommendation()
    onRevChanged: {
        topList = DssStore.rankedThemesAtCursor().slice(0, 3);
        backupObj = DssStore.backupRecommendation();
    }

    function buildBriefText() {
        var lines = [];
        lines.push("ĐÀ LẠT OTA DSS | " + DssStore.weekLabel(DssStore.rangeStartIdx) + " - " + DssStore.weekLabel(DssStore.rangeEndIdx) + " (@" + DssStore.weekLabel(DssStore.cursorIdx) + ")");
        for (var i = 0; i < topList.length; i++) {
            var item = topList[i];
            lines.push("#" + (i + 1) + " " + item.name + " [" + Math.round(item.composite * 100) + "] | " + item.segment + " | " + item.keywords);
        }
        if (backupObj) {
            lines.push("Backup: " + backupObj.name + " [" + Math.round(backupObj.composite * 100) + "]");
        }
        return lines.join("\n");
    }

    TextEdit {
        id: clipHelper
        visible: false
        text: root.buildBriefText()
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(18 / 255, 30 / 255, 25 / 255, 0.55)
        MouseArea { anchors.fill: parent; onClicked: DssStore.reportModalOpen = false }
    }

    Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width - 80, 680)
        implicitHeight: modalCol.implicitHeight + 32
        radius: ThemeTokens.radiusLg
        color: ThemeTokens.bgCard
        border.color: ThemeTokens.borderSubtle

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            id: modalCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 18
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: DssStore.t("reportTitle")
                    font.family: ThemeTokens.fontFamily
                    font.pixelSize: 16
                    font.weight: Font.Bold
                    color: ThemeTokens.textPrimary
                    Layout.fillWidth: true
                }
                Rectangle {
                    implicitWidth: 96
                    implicitHeight: 24
                    radius: 6
                    color: ThemeTokens.accentSoft
                    Text {
                        anchors.centerIn: parent
                        text: DssStore.weekLabel(DssStore.rangeStartIdx) + " – " + DssStore.weekLabel(DssStore.rangeEndIdx)
                        font.pixelSize: 11
                        font.weight: Font.Bold
                        color: ThemeTokens.accentPrimary
                    }
                }
                Rectangle {
                    implicitWidth: 26; implicitHeight: 26; radius: 6
                    color: ThemeTokens.bgSubtle
                    Text { anchors.centerIn: parent; text: "✕"; font.pixelSize: 11; color: ThemeTokens.textPrimary }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: DssStore.reportModalOpen = false }
                }
            }

            // 3 compact tag cards (zero prose sentences!)
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                RoleTagCard {
                    title: DssStore.t("roleManager")
                    accent: ThemeTokens.accentPrimary
                    val1: root.topList.length > 0 ? ("#1 " + root.topList[0].name + " (" + Math.round(root.topList[0].composite * 100) + ")") : "-"
                    val2: root.topList.length > 0 ? root.topList[0].segment : "-"
                    val3: root.backupObj ? ("🏠 " + root.backupObj.name) : "-"
                }

                RoleTagCard {
                    title: DssStore.t("roleContent")
                    accent: ThemeTokens.accentWarm
                    val1: root.topList.length > 0 ? root.topList[0].keywords : "-"
                    val2: root.topList.length > 1 ? root.topList[1].keywords : "-"
                    val3: DssStore.weekLabel(DssStore.cursorIdx)
                }

                RoleTagCard {
                    title: DssStore.t("rolePartner")
                    accent: "#2A6B8F"
                    val1: root.topList.length > 0 ? root.topList[0].name : "-"
                    val2: root.backupObj ? ("Backup: " + root.backupObj.name) : "-"
                    val3: DssStore.simForceRain ? "🌧 Indoor Priority" : "☀ Normal Ops"
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    visible: DssStore.feedbackToast.length > 0
                    text: "✓ " + DssStore.feedbackToast
                    font.family: ThemeTokens.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.Bold
                    color: ThemeTokens.positive
                }

                Item { Layout.fillWidth: true }

                Button {
                    text: DssStore.t("copyBtn")
                    onClicked: {
                        clipHelper.text = root.buildBriefText();
                        clipHelper.selectAll();
                        clipHelper.copy();
                        DssStore.feedbackToast = DssStore.t("copiedMsg");
                    }
                }
                Button {
                    text: DssStore.t("feedbackBtn")
                    highlighted: true
                    onClicked: DssStore.applyFeedbackFromTop()
                }
                Button {
                    text: DssStore.t("closeBtn")
                    onClicked: DssStore.reportModalOpen = false
                }
            }
        }
    }

    component RoleTagCard: Rectangle {
        id: rCard
        property string title: ""
        property color accent: ThemeTokens.accentPrimary
        property string val1: ""
        property string val2: ""
        property string val3: ""

        Layout.fillWidth: true
        implicitHeight: rCol.implicitHeight + 18
        radius: ThemeTokens.radiusSm
        color: ThemeTokens.bgSubtle
        border.color: ThemeTokens.borderSubtle

        ColumnLayout {
            id: rCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 10
            spacing: 6

            Text {
                text: rCard.title
                font.family: ThemeTokens.fontFamily
                font.pixelSize: 12
                font.weight: Font.Bold
                color: rCard.accent
            }
            Text { text: rCard.val1; font.pixelSize: 11; font.weight: Font.DemiBold; color: ThemeTokens.textPrimary; wrapMode: Text.WordWrap; Layout.fillWidth: true }
            Text { text: rCard.val2; font.pixelSize: 11; color: ThemeTokens.textSecondary; wrapMode: Text.WordWrap; Layout.fillWidth: true }
            Text { text: rCard.val3; font.pixelSize: 10; color: ThemeTokens.textMuted; wrapMode: Text.WordWrap; Layout.fillWidth: true }
        }
    }
}
