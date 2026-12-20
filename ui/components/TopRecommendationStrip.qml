import QtQuick
import QtQuick.Layouts
import ".."

ColumnLayout {
    id: root
    spacing: 10

    readonly property int rev: DssStore.dataRevision
    property var topThemes: DssStore.rankedThemesAtCursor().slice(0, 3)
    onRevChanged: topThemes = DssStore.rankedThemesAtCursor().slice(0, 3)

    Connections {
        target: DssStore
        function onCursorIdxChanged() { root.topThemes = DssStore.rankedThemesAtCursor().slice(0, 3); }
        function onSelectedSegmentChanged() { root.topThemes = DssStore.rankedThemesAtCursor().slice(0, 3); }
    }

    // Single compact Context Bar: Segment Filter + Quick Window Presets + Brief Button
    RowLayout {
        Layout.fillWidth: true
        spacing: 6

        SegmentChip { label: DssStore.t("segAll");       segId: "all" }
        SegmentChip { label: DssStore.t("segTeenagers"); segId: "teenagers" }
        SegmentChip { label: DssStore.t("segAdults");    segId: "adults" }
        SegmentChip { label: DssStore.t("segFamilies");  segId: "families" }

        Item { Layout.fillWidth: true }

        // Quick window presets (Google Trends pattern)
        RangePresetBtn { label: "4W" }
        RangePresetBtn { label: "8W" }
        RangePresetBtn { label: "Season" }
        RangePresetBtn { label: "All" }

        Rectangle {
            implicitWidth: repTxt.implicitWidth + 18
            implicitHeight: 28
            radius: ThemeTokens.radiusSm
            color: repMouse.containsMouse ? "#B45C2D" : ThemeTokens.accentWarm

            Text {
                id: repTxt
                anchors.centerIn: parent
                text: "↗ " + DssStore.t("exportBrief")
                font.family: ThemeTokens.fontFamily
                font.pixelSize: 11
                font.weight: Font.Bold
                color: "#FFFFFF"
            }

            MouseArea {
                id: repMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    DssStore.feedbackToast = "";
                    DssStore.reportModalOpen = true;
                }
            }
        }
    }

    // Top 1-3 Compact Leaderboard Cards with Inline Sparklines
    RowLayout {
        Layout.fillWidth: true
        spacing: 10

        Repeater {
            model: root.topThemes
            delegate: Rectangle {
                id: card
                required property int index
                required property var modelData

                Layout.fillWidth: true
                implicitHeight: cardCol.implicitHeight + 18
                radius: ThemeTokens.radiusMd
                color: ThemeTokens.bgCard
                border.color: card.index === 0 ? card.modelData.color : ThemeTokens.borderSubtle
                border.width: card.index === 0 ? 1.5 : 1

                ColumnLayout {
                    id: cardCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 9
                    spacing: 5

                    // Row 1: #Rank + Name + Score + Sparkline
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Rectangle {
                            implicitWidth: 20
                            implicitHeight: 20
                            radius: 5
                            color: card.modelData.color
                            Text {
                                anchors.centerIn: parent
                                text: "#" + (card.index + 1)
                                font.family: ThemeTokens.fontFamily
                                font.pixelSize: 10
                                font.weight: Font.Bold
                                color: "#FFFFFF"
                            }
                        }

                        Text {
                            text: card.modelData.name
                            font.family: ThemeTokens.fontFamily
                            font.pixelSize: 13
                            font.weight: Font.Bold
                            color: ThemeTokens.textPrimary
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        // Inline Sparkline (Exploding Topics style)
                        Canvas {
                            id: sparkCanvas
                            implicitWidth: 54
                            implicitHeight: 18
                            property var pts: card.modelData.spark
                            property color lineColor: card.modelData.color
                            Component.onCompleted: requestPaint()
                            onPtsChanged: requestPaint()

                            onPaint: {
                                var ctx = getContext("2d");
                                ctx.clearRect(0, 0, width, height);
                                if (!pts || pts.length < 2) return;
                                ctx.beginPath();
                                ctx.lineWidth = 1.8;
                                ctx.strokeStyle = lineColor;
                                for (var i = 0; i < pts.length; i++) {
                                    var px = (i / (pts.length - 1)) * (width - 4) + 2;
                                    var py = (height - 3) - pts[i] * (height - 6);
                                    if (i === 0) ctx.moveTo(px, py);
                                    else ctx.lineTo(px, py);
                                }
                                ctx.stroke();
                            }
                        }

                        Text {
                            text: String(Math.round(card.modelData.composite * 100))
                            font.family: ThemeTokens.fontFamily
                            font.pixelSize: 16
                            font.weight: Font.Bold
                            color: card.modelData.color
                        }
                    }

                    // Row 2: Keywords (compact) + Segment tag + Freshness badge
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Text {
                            text: card.modelData.keywords
                            font.family: ThemeTokens.fontFamily
                            font.pixelSize: 10
                            color: ThemeTokens.textSecondary
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        Rectangle {
                            implicitWidth: segTxt.implicitWidth + 10
                            implicitHeight: 18
                            radius: 9
                            color: ThemeTokens.bgPanel
                            Text {
                                id: segTxt
                                anchors.centerIn: parent
                                text: card.modelData.segment
                                font.family: ThemeTokens.fontFamily
                                font.pixelSize: 10
                                color: ThemeTokens.textPrimary
                            }
                        }

                        Rectangle {
                            implicitWidth: fTxt.implicitWidth + 10
                            implicitHeight: 18
                            radius: 9
                            color: card.modelData.freshness === "rising" ? ThemeTokens.positiveSoft :
                                   (card.modelData.freshness === "cooling" ? ThemeTokens.negativeSoft : ThemeTokens.warningSoft)
                            Text {
                                id: fTxt
                                anchors.centerIn: parent
                                text: card.modelData.freshness === "rising" ? DssStore.t("freshRising") :
                                      (card.modelData.freshness === "cooling" ? DssStore.t("freshCooling") : DssStore.t("freshPeak"))
                                font.family: ThemeTokens.fontFamily
                                font.pixelSize: 10
                                font.weight: Font.Bold
                                color: card.modelData.freshness === "rising" ? ThemeTokens.positive :
                                       (card.modelData.freshness === "cooling" ? ThemeTokens.negative : ThemeTokens.warning)
                            }
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: DssStore.expandedThemeKey = card.modelData.key
                }
            }
        }
    }

    component SegmentChip: Rectangle {
        id: chip
        property string label: ""
        property string segId: "all"
        readonly property bool active: DssStore.selectedSegment === chip.segId

        implicitWidth: chipTxt.implicitWidth + 16
        implicitHeight: 28
        radius: 14
        color: chip.active ? ThemeTokens.accentPrimary : (chipMouse.containsMouse ? ThemeTokens.bgPanel : ThemeTokens.bgCard)
        border.color: chip.active ? ThemeTokens.accentPrimary : ThemeTokens.borderSubtle

        Text {
            id: chipTxt
            anchors.centerIn: parent
            text: chip.label
            font.family: ThemeTokens.fontFamily
            font.pixelSize: 11
            font.weight: chip.active ? Font.DemiBold : Font.Medium
            color: chip.active ? "#FFFFFF" : ThemeTokens.textSecondary
        }

        MouseArea {
            id: chipMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                DssStore.selectedSegment = chip.segId;
                DssStore.dataRevision += 1;
            }
        }
    }

    component RangePresetBtn: Rectangle {
        id: rBtn
        property string label: ""
        implicitWidth: rTxt.implicitWidth + 14
        implicitHeight: 26
        radius: 6
        color: rMouse.containsMouse ? ThemeTokens.bgPanel : ThemeTokens.bgCard
        border.color: ThemeTokens.borderSubtle

        Text {
            id: rTxt
            anchors.centerIn: parent
            text: rBtn.label
            font.family: ThemeTokens.fontFamily
            font.pixelSize: 10
            font.weight: Font.DemiBold
            color: ThemeTokens.textSecondary
        }

        MouseArea {
            id: rMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: DssStore.applyRangePreset(rBtn.label)
        }
    }
}
