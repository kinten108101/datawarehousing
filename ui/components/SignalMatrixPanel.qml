pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import ".."

Rectangle {
    id: root
    implicitHeight: matrixCol.implicitHeight + 24
    radius: ThemeTokens.radiusMd
    color: ThemeTokens.bgCard
    border.color: ThemeTokens.borderSubtle
    border.width: 1

    readonly property int rev: DssStore.dataRevision
    property var rowsModel: DssStore.rankedThemesAtCursor()
    onRevChanged: rowsModel = DssStore.rankedThemesAtCursor()

    Connections {
        target: DssStore
        function onCursorIdxChanged() { root.rowsModel = DssStore.rankedThemesAtCursor(); }
        function onSelectedSegmentChanged() { root.rowsModel = DssStore.rankedThemesAtCursor(); }
        function onExpandedThemeKeyChanged() { root.rowsModel = DssStore.rankedThemesAtCursor(); }
    }

    function fmtDelta(val) {
        return (val >= 0 ? "+" : "") + val.toFixed(1) + "%";
    }

    ColumnLayout {
        id: matrixCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 14
        spacing: 8

        // Compact header + factor legend dots
        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Text {
                text: DssStore.t("matrixTitle")
                font.family: ThemeTokens.fontFamily
                font.pixelSize: 14
                font.weight: Font.Bold
                color: ThemeTokens.textPrimary
            }

            RowLayout {
                spacing: 10
                LegendDot { dotColor: ThemeTokens.factorSeasonal;  dotLabel: "S" }
                LegendDot { dotColor: ThemeTokens.factorMomentary; dotLabel: "M" }
                LegendDot { dotColor: ThemeTokens.factorSentiment; dotLabel: "Sent" }
                LegendDot { dotColor: ThemeTokens.factorWeather;   dotLabel: "W" }
            }

            Item { Layout.fillWidth: true }

            // Column labels
            Text { text: DssStore.t("colSent");  font.pixelSize: 11; color: ThemeTokens.textMuted; Layout.preferredWidth: 56; horizontalAlignment: Text.AlignRight }
            Text { text: DssStore.t("colWeath"); font.pixelSize: 11; color: ThemeTokens.textMuted; Layout.preferredWidth: 52; horizontalAlignment: Text.AlignRight }
            Text { text: DssStore.t("colScore"); font.pixelSize: 11; color: ThemeTokens.textMuted; Layout.preferredWidth: 44; horizontalAlignment: Text.AlignRight }
        }

        // Visual breakdown rows (zero prose!)
        Repeater {
            model: root.rowsModel
            delegate: Rectangle {
                id: rowItem
                required property int index
                required property var modelData
                readonly property bool expanded: DssStore.expandedThemeKey === rowItem.modelData.key

                Layout.fillWidth: true
                implicitHeight: rowCol.implicitHeight + 12
                radius: ThemeTokens.radiusSm
                color: rowItem.expanded ? ThemeTokens.bgSubtle : ThemeTokens.bgCard
                border.color: rowItem.expanded ? ThemeTokens.borderStrong : ThemeTokens.borderSubtle

                ColumnLayout {
                    id: rowCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 6
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        // Rank + Color dot + Name
                        RowLayout {
                            Layout.preferredWidth: 185
                            spacing: 6

                            Rectangle {
                                implicitWidth: 18
                                implicitHeight: 18
                                radius: 5
                                color: rowItem.modelData.color
                                Text {
                                    anchors.centerIn: parent
                                    text: String(rowItem.index + 1)
                                    font.family: ThemeTokens.fontFamily
                                    font.pixelSize: 10
                                    font.weight: Font.Bold
                                    color: "#FFFFFF"
                                }
                            }

                            Text {
                                text: rowItem.modelData.name
                                font.family: ThemeTokens.fontFamily
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                color: ThemeTokens.textPrimary
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }

                        // Segment + Outdoor/Indoor icon chip
                        Rectangle {
                            implicitWidth: segChipTxt.implicitWidth + 12
                            implicitHeight: 20
                            radius: 10
                            color: ThemeTokens.bgPanel
                            Text {
                                id: segChipTxt
                                anchors.centerIn: parent
                                text: (rowItem.modelData.isOutdoor ? "☀ " : "🏠 ") + rowItem.modelData.segment
                                font.family: ThemeTokens.fontFamily
                                font.pixelSize: 10
                                color: ThemeTokens.textSecondary
                            }
                        }

                        // 4-Factor Weighted Stacked Contribution Bar
                        Item {
                            id: barHost
                            Layout.fillWidth: true
                            implicitHeight: 16

                            readonly property var nw: DssStore.normalizedWeights()
                            readonly property real vS: rowItem.modelData.seasonal  * barHost.nw.w1
                            readonly property real vM: rowItem.modelData.momentary * barHost.nw.w2
                            readonly property real vR: rowItem.modelData.sentiment * barHost.nw.w3
                            readonly property real vW: rowItem.modelData.weather   * barHost.nw.w4

                            Rectangle {
                                anchors.fill: parent
                                radius: 4
                                color: ThemeTokens.bgPanel
                                clip: true

                                Row {
                                    id: stackRow
                                    anchors.fill: parent
                                    Rectangle { width: Math.max(2, stackRow.width * barHost.vS); height: stackRow.height; color: ThemeTokens.factorSeasonal }
                                    Rectangle { width: Math.max(2, stackRow.width * barHost.vM); height: stackRow.height; color: ThemeTokens.factorMomentary }
                                    Rectangle { width: Math.max(2, stackRow.width * barHost.vR); height: stackRow.height; color: ThemeTokens.factorSentiment }
                                    Rectangle { width: Math.max(2, stackRow.width * barHost.vW); height: stackRow.height; color: ThemeTokens.factorWeather }
                                }
                            }
                        }

                        // Sentiment Delta
                        Text {
                            text: root.fmtDelta(rowItem.modelData.sentPct)
                            font.family: ThemeTokens.fontFamily
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                            color: rowItem.modelData.sentPct >= 0.2 ? ThemeTokens.positive :
                                   (rowItem.modelData.sentPct <= -0.2 ? ThemeTokens.negative : ThemeTokens.textMuted)
                            Layout.preferredWidth: 56
                            horizontalAlignment: Text.AlignRight
                        }

                        // Weather Fit Score
                        Text {
                            text: rowItem.modelData.weather.toFixed(2)
                            font.family: ThemeTokens.fontFamily
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            color: ThemeTokens.textPrimary
                            Layout.preferredWidth: 52
                            horizontalAlignment: Text.AlignRight
                        }

                        // Composite Score
                        Text {
                            text: String(Math.round(rowItem.modelData.composite * 100))
                            font.family: ThemeTokens.fontFamily
                            font.pixelSize: 13
                            font.weight: Font.Bold
                            color: rowItem.modelData.color
                            Layout.preferredWidth: 44
                            horizontalAlignment: Text.AlignRight
                        }
                    }

                    // Optional compact numeric drill-down chips when clicked (NO prose!)
                    RowLayout {
                        visible: rowItem.expanded
                        Layout.fillWidth: true
                        Layout.leftMargin: 24
                        spacing: 8

                        MetricChip { label: "S " + rowItem.modelData.seasonal.toFixed(2);  chipColor: ThemeTokens.factorSeasonal }
                        MetricChip { label: "M " + rowItem.modelData.momentary.toFixed(2); chipColor: ThemeTokens.factorMomentary }
                        MetricChip { label: "Sent " + rowItem.modelData.sentiment.toFixed(2); chipColor: ThemeTokens.factorSentiment }
                        MetricChip { label: "W " + rowItem.modelData.weather.toFixed(2);   chipColor: ThemeTokens.factorWeather }
                        MetricChip { label: "★ " + rowItem.modelData.mentions + " (" + rowItem.modelData.posRatio + "%)"; chipColor: ThemeTokens.textSecondary }

                        Text {
                            text: rowItem.modelData.keywords
                            font.family: ThemeTokens.fontFamily
                            font.pixelSize: 10
                            color: ThemeTokens.textMuted
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: DssStore.expandedThemeKey = (rowItem.expanded ? "" : rowItem.modelData.key)
                }
            }
        }
    }

    component LegendDot: RowLayout {
        id: lDot
        property color dotColor: ThemeTokens.accentPrimary
        property string dotLabel: ""
        spacing: 4

        Rectangle { implicitWidth: 8; implicitHeight: 8; radius: 2; color: lDot.dotColor }
        Text { text: lDot.dotLabel; font.pixelSize: 10; font.weight: Font.Medium; color: ThemeTokens.textSecondary }
    }

    component MetricChip: Rectangle {
        id: mChip
        property string label: ""
        property color chipColor: ThemeTokens.textPrimary
        implicitWidth: mTxt.implicitWidth + 10
        implicitHeight: 18
        radius: 4
        color: ThemeTokens.bgCard
        border.color: ThemeTokens.borderSubtle

        Text {
            id: mTxt
            anchors.centerIn: parent
            text: mChip.label
            font.family: ThemeTokens.fontFamily
            font.pixelSize: 10
            font.weight: Font.DemiBold
            color: mChip.chipColor
        }
    }
}
