import QtQuick
import QtQuick.Layouts
import ".."

Rectangle {
    id: root
    implicitHeight: simRow.implicitHeight + 18
    radius: ThemeTokens.radiusMd
    color: ThemeTokens.bgCard
    border.color: ThemeTokens.borderSubtle
    border.width: 1

    readonly property int rev: DssStore.dataRevision
    property var backupTheme: DssStore.backupRecommendation()
    onRevChanged: backupTheme = DssStore.backupRecommendation()

    Connections {
        target: DssStore
        function onCursorIdxChanged() { root.backupTheme = DssStore.backupRecommendation(); }
        function onSelectedSegmentChanged() { root.backupTheme = DssStore.backupRecommendation(); }
    }

    // Single compact What-If Dock row
    RowLayout {
        id: simRow
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        spacing: 8

        SimPill {
            label: DssStore.t("simRain")
            active: DssStore.simForceRain
            onToggled: { DssStore.simForceRain = !DssStore.simForceRain; DssStore.dataRevision += 1; DssStore.syncWhatIfQuery(); }
        }
        SimPill {
            label: DssStore.t("simCold")
            active: DssStore.simColdSnap
            onToggled: { DssStore.simColdSnap = !DssStore.simColdSnap; DssStore.dataRevision += 1; DssStore.syncWhatIfQuery(); }
        }
        SimPill {
            label: DssStore.t("simHoliday")
            active: DssStore.simHolidayPeak
            onToggled: { DssStore.simHolidayPeak = !DssStore.simHolidayPeak; DssStore.dataRevision += 1; DssStore.syncWhatIfQuery(); }
        }
        SimPill {
            label: DssStore.t("simViral")
            active: DssStore.simMomentaryBoost
            onToggled: { DssStore.simMomentaryBoost = !DssStore.simMomentaryBoost; DssStore.dataRevision += 1; DssStore.syncWhatIfQuery(); }
        }

        // Divider
        Rectangle { implicitWidth: 1; implicitHeight: 20; color: ThemeTokens.borderSubtle }

        // Weight Presets
        PresetChip { label: DssStore.t("presetBal");   presetId: "balanced" }
        PresetChip { label: DssStore.t("presetViral"); presetId: "viral" }
        PresetChip { label: DssStore.t("presetSafe");  presetId: "safe" }

        Item { Layout.fillWidth: true }

        // Reset pill
        Rectangle {
            visible: DssStore.simForceRain || DssStore.simColdSnap || DssStore.simHolidayPeak || DssStore.simMomentaryBoost || DssStore.weightPreset !== "balanced"
            implicitWidth: rstTxt.implicitWidth + 14
            implicitHeight: 28
            radius: 6
            color: ThemeTokens.bgSubtle
            border.color: ThemeTokens.borderSubtle
            Text {
                id: rstTxt
                anchors.centerIn: parent
                text: "↺ " + DssStore.t("reset")
                font.family: ThemeTokens.fontFamily
                font.pixelSize: 11
                color: ThemeTokens.accentWarm
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: DssStore.resetSimulations()
            }
        }

        // Compact Backup Badge (Q4)
        Rectangle {
            visible: root.backupTheme !== null
            implicitWidth: bkRow.implicitWidth + 16
            implicitHeight: 30
            radius: ThemeTokens.radiusSm
            color: DssStore.simForceRain ? ThemeTokens.accentWarmSoft : ThemeTokens.positiveSoft
            border.color: DssStore.simForceRain ? ThemeTokens.accentWarm : ThemeTokens.positive

            RowLayout {
                id: bkRow
                anchors.centerIn: parent
                spacing: 6
                Text {
                    text: DssStore.t("backupLabel") + ":"
                    font.family: ThemeTokens.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.Bold
                    color: DssStore.simForceRain ? ThemeTokens.accentWarm : ThemeTokens.positive
                }
                Text {
                    text: root.backupTheme ? ("🏠 " + root.backupTheme.name + " (" + Math.round(root.backupTheme.composite * 100) + ")") : ""
                    font.family: ThemeTokens.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    color: ThemeTokens.textPrimary
                }
            }
        }
    }

    component SimPill: Rectangle {
        id: pill
        property string label: ""
        property bool active: false
        signal toggled()

        implicitWidth: pillTxt.implicitWidth + 18
        implicitHeight: 30
        radius: 6
        color: pill.active ? ThemeTokens.bgPillActive : (pillMouse.containsMouse ? ThemeTokens.bgPanel : ThemeTokens.bgSubtle)
        border.color: pill.active ? ThemeTokens.accentPrimary : ThemeTokens.borderSubtle

        Text {
            id: pillTxt
            anchors.centerIn: parent
            text: pill.label
            font.family: ThemeTokens.fontFamily
            font.pixelSize: 11
            font.weight: pill.active ? Font.DemiBold : Font.Medium
            color: pill.active ? "#FFFFFF" : ThemeTokens.textPrimary
        }

        MouseArea {
            id: pillMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: pill.toggled()
        }
    }

    component PresetChip: Rectangle {
        id: pChip
        property string label: ""
        property string presetId: "balanced"
        readonly property bool active: DssStore.weightPreset === pChip.presetId

        implicitWidth: pTxt.implicitWidth + 14
        implicitHeight: 28
        radius: 6
        color: pChip.active ? ThemeTokens.accentSoft : "transparent"
        border.color: pChip.active ? ThemeTokens.accentPrimary : ThemeTokens.borderSubtle

        Text {
            id: pTxt
            anchors.centerIn: parent
            text: pChip.label
            font.family: ThemeTokens.fontFamily
            font.pixelSize: 10
            font.weight: pChip.active ? Font.Bold : Font.Normal
            color: pChip.active ? ThemeTokens.accentPrimary : ThemeTokens.textSecondary
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: DssStore.applyWeightPreset(pChip.presetId)
        }
    }
}
