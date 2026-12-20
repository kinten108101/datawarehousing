import QtQuick
import QtQuick.Layouts
import ".."

Rectangle {
    id: root
    implicitHeight: 332
    radius: ThemeTokens.radiusMd
    color: ThemeTokens.bgCard
    border.color: ThemeTokens.borderSubtle
    border.width: 1

    readonly property int totalW: DssStore.totalWeeks
    readonly property real chartPadLeft: 32
    readonly property real chartPadRight: 38
    readonly property real chartPadTop: 14
    readonly property real chartPadBottom: 24
    readonly property real brushPadX: 12

    readonly property int rev: DssStore.dataRevision
    property var legendModel: DssStore.rankedThemesAtCursor()
    onRevChanged: {
        legendModel = DssStore.rankedThemesAtCursor();
        trendsCanvas.requestPaint();
        miniCanvas.requestPaint();
    }

    Connections {
        target: DssStore
        function onRangeStartIdxChanged() {
            trendsCanvas.requestPaint();
            miniCanvas.requestPaint();
        }
        function onRangeEndIdxChanged() {
            trendsCanvas.requestPaint();
            miniCanvas.requestPaint();
        }
        function onCursorIdxChanged() {
            root.legendModel = DssStore.rankedThemesAtCursor();
            trendsCanvas.requestPaint();
        }
        function onSelectedSegmentChanged() {
            root.legendModel = DssStore.rankedThemesAtCursor();
            trendsCanvas.requestPaint();
            miniCanvas.requestPaint();
        }
    }

    function xForWindowIdx(weekIdx, w) {
        var span = Math.max(1, DssStore.rangeEndIdx - DssStore.rangeStartIdx);
        var rel = (weekIdx - DssStore.rangeStartIdx) / span;
        return chartPadLeft + rel * Math.max(1, w - chartPadLeft - chartPadRight);
    }

    function weekForChartX(xPos, w) {
        var span = Math.max(1, DssStore.rangeEndIdx - DssStore.rangeStartIdx);
        var drawW = Math.max(1, w - chartPadLeft - chartPadRight);
        var ratio = Math.max(0, Math.min(1, (xPos - chartPadLeft) / drawW));
        return DssStore.rangeStartIdx + Math.round(ratio * span);
    }

    function xForBrushWeek(idx, w) {
        if (totalW <= 1) return brushPadX;
        return brushPadX + (idx / (totalW - 1)) * Math.max(1, w - 2 * brushPadX);
    }

    function weekForBrushX(xPos, w) {
        var span = Math.max(1, w - 2 * brushPadX);
        var ratio = Math.max(0, Math.min(1, (xPos - brushPadX) / span));
        return Math.round(ratio * (totalW - 1));
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 8

        // Header: Title + Clickable Legend Pills + Window Date Pill
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Text {
                text: DssStore.t("trendTitle")
                font.family: ThemeTokens.fontFamily
                font.pixelSize: 14
                font.weight: Font.Bold
                color: ThemeTokens.textPrimary
            }

            // Interactive legend pills (toggle curve visibility)
            RowLayout {
                spacing: 6
                Repeater {
                    model: root.legendModel
                    delegate: Rectangle {
                        id: legPill
                        required property var modelData
                        readonly property bool shown: DssStore.isThemeVisibleOnChart(legPill.modelData.key)

                        implicitWidth: legRow.implicitWidth + 14
                        implicitHeight: 24
                        radius: 12
                        color: legPill.shown ? ThemeTokens.bgSubtle : "transparent"
                        border.color: legPill.shown ? legPill.modelData.color : ThemeTokens.borderSubtle
                        opacity: legPill.shown ? 1.0 : 0.45

                        RowLayout {
                            id: legRow
                            anchors.centerIn: parent
                            spacing: 5

                            Rectangle {
                                implicitWidth: 8
                                implicitHeight: 8
                                radius: 4
                                color: legPill.modelData.color
                            }
                            Text {
                                text: legPill.modelData.name
                                font.family: ThemeTokens.fontFamily
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                color: ThemeTokens.textPrimary
                            }
                            Text {
                                text: Math.round(legPill.modelData.composite * 100)
                                font.family: ThemeTokens.fontFamily
                                font.pixelSize: 11
                                font.weight: Font.Bold
                                color: legPill.modelData.color
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: DssStore.toggleThemeChartVisibility(legPill.modelData.key)
                        }
                    }
                }
            }

            Item { Layout.fillWidth: true }

            // Date window badge + Weather snapshot
            Rectangle {
                implicitWidth: rangeTxt.implicitWidth + 16
                implicitHeight: 24
                radius: 6
                color: ThemeTokens.bgSubtle
                border.color: ThemeTokens.borderSubtle

                Text {
                    id: rangeTxt
                    anchors.centerIn: parent
                    text: DssStore.weekLabel(DssStore.rangeStartIdx) + " – " + DssStore.weekLabel(DssStore.rangeEndIdx)
                    font.family: ThemeTokens.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    color: ThemeTokens.textPrimary
                }
            }
        }

        // Main Multi-Line Time Series Area
        Rectangle {
            id: chartBox
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: ThemeTokens.radiusSm
            color: ThemeTokens.bgSubtle
            border.color: ThemeTokens.borderSubtle

            onWidthChanged: trendsCanvas.requestPaint()
            onHeightChanged: trendsCanvas.requestPaint()

            Canvas {
                id: trendsCanvas
                anchors.fill: parent
                onPaint: {
                    var ctx = getContext("2d");
                    ctx.clearRect(0, 0, width, height);

                    var sIdx = DssStore.rangeStartIdx;
                    var eIdx = DssStore.rangeEndIdx;
                    var drawW = Math.max(1, width - root.chartPadLeft - root.chartPadRight);
                    var drawH = Math.max(1, height - root.chartPadTop - root.chartPadBottom);

                    // Horizontal scale lines & left labels (25, 50, 75, 100)
                    ctx.strokeStyle = "rgba(24, 37, 32, 0.08)";
                    ctx.lineWidth = 1;
                    ctx.font = "10px 'Segoe UI'";
                    ctx.fillStyle = "#7E8C85";
                    ctx.textBaseline = "middle";

                    var ticks = [0.25, 0.50, 0.75, 1.0];
                    for (var g = 0; g < ticks.length; g++) {
                        var gy = root.chartPadTop + (1.0 - ticks[g]) * drawH;
                        ctx.beginPath();
                        ctx.moveTo(root.chartPadLeft, gy);
                        ctx.lineTo(root.chartPadLeft + drawW, gy);
                        ctx.stroke();
                        ctx.fillText(String(Math.round(ticks[g] * 100)), 6, gy);
                    }

                    // Curves
                    if (DssStore.weeks.length === 0) return;
                    var themes = DssStore.themes;
                    for (var ti = 0; ti < themes.length; ti++) {
                        var th = themes[ti];
                        if (!th.active || !DssStore.themeMatchesSegment(th) || !DssStore.isThemeVisibleOnChart(th.key)) continue;

                        var color = ThemeTokens.themeColors[ti % ThemeTokens.themeColors.length];
                        var pts = [];

                        for (var wi = sIdx; wi <= eIdx; wi++) {
                            var val = DssStore.componentAt(ti, wi).composite;
                            pts.push({
                                x: root.xForWindowIdx(wi, width),
                                y: root.chartPadTop + (1.0 - val) * drawH
                            });
                        }

                        ctx.beginPath();
                        ctx.lineWidth = 2.6;
                        ctx.strokeStyle = color;
                        for (var p = 0; p < pts.length; p++) {
                            if (p === 0) {
                                ctx.moveTo(pts[p].x, pts[p].y);
                            } else {
                                var prev = pts[p - 1];
                                var curr = pts[p];
                                var midX = (prev.x + curr.x) / 2;
                                ctx.bezierCurveTo(midX, prev.y, midX, curr.y, curr.x, curr.y);
                            }
                        }
                        ctx.stroke();

                        // Point dot at cursor
                        var cursorRel = DssStore.cursorIdx - sIdx;
                        if (cursorRel >= 0 && cursorRel < pts.length) {
                            var cp = pts[cursorRel];
                            ctx.beginPath();
                            ctx.fillStyle = color;
                            ctx.arc(cp.x, cp.y, 4.5, 0, Math.PI * 2);
                            ctx.fill();
                            ctx.strokeStyle = "#FFFFFF";
                            ctx.lineWidth = 1.8;
                            ctx.stroke();
                        }
                    }

                    // X-axis dates + concise weather icons (Open-Meteo overlay)
                    ctx.font = "10px 'Segoe UI'";
                    ctx.fillStyle = "#55645D";
                    ctx.textBaseline = "bottom";
                    var step = Math.max(1, Math.floor((eIdx - sIdx) / 5));
                    for (var wi2 = sIdx; wi2 <= eIdx; wi2 += step) {
                        var wObj = DssStore.weeks[wi2];
                        var wx = root.xForWindowIdx(wi2, width);
                        var icon = (DssStore.simForceRain || wObj.precipMm > 5.0) ? "🌧" : (wObj.tempC <= 15.0 ? "❄" : "☀");
                        ctx.fillText(wObj.code + " " + icon + Math.round(wObj.tempC) + "°", wx - 18, height - 4);
                    }
                }
            }

            // Crosshair drag/click
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onPressed: function(mouse) { DssStore.setCursor(root.weekForChartX(mouse.x, chartBox.width)); }
                onPositionChanged: function(mouse) { if (pressed) DssStore.setCursor(root.weekForChartX(mouse.x, chartBox.width)); }
            }

            // Crosshair line + floating compact pill
            Item {
                id: crosshairItem
                x: root.xForWindowIdx(DssStore.cursorIdx, chartBox.width)
                y: 0
                width: 1
                height: chartBox.height - 20

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 4
                    width: 1.5
                    height: parent.height - 4
                    color: ThemeTokens.accentWarm
                }

                Rectangle {
                    y: 4
                    x: (crosshairItem.x > chartBox.width - 120) ? -104 : 6
                    width: tipTxt.implicitWidth + 12
                    height: 20
                    radius: 4
                    color: ThemeTokens.accentPrimary

                    Text {
                        id: tipTxt
                        anchors.centerIn: parent
                        text: (DssStore.weeks.length > 0 && DssStore.cursorIdx >= 0 && DssStore.cursorIdx < DssStore.weeks.length)
                              ? (DssStore.weekLabel(DssStore.cursorIdx) + " • " +
                                 DssStore.weeks[DssStore.cursorIdx].tempC.toFixed(0) + "°C " +
                                 (DssStore.simForceRain ? "🌧" : (DssStore.weeks[DssStore.cursorIdx].precipMm > 5 ? "🌧" : "☀")))
                              : ""
                        font.family: ThemeTokens.fontFamily
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        color: "#FFFFFF"
                    }
                }
            }
        }

        // Docked Bottom Dual-Handle Brush Minimap (Google Trends / Glimpse pattern)
        Rectangle {
            id: minimapBox
            Layout.fillWidth: true
            implicitHeight: 46
            radius: ThemeTokens.radiusSm
            color: ThemeTokens.bgSubtle
            border.color: ThemeTokens.borderSubtle

            onWidthChanged: miniCanvas.requestPaint()

            Canvas {
                id: miniCanvas
                anchors.fill: parent
                onPaint: {
                    var ctx = getContext("2d");
                    ctx.clearRect(0, 0, width, height);

                    var x1 = root.xForBrushWeek(DssStore.rangeStartIdx, width);
                    var x2 = root.xForBrushWeek(DssStore.rangeEndIdx, width);

                    ctx.fillStyle = "rgba(24, 37, 32, 0.08)";
                    ctx.fillRect(0, 0, x1, height);
                    ctx.fillRect(x2, 0, width - x2, height);

                    ctx.fillStyle = "rgba(30, 58, 50, 0.08)";
                    ctx.fillRect(x1, 0, x2 - x1, height);

                    if (DssStore.weeks.length === 0) return;
                    var themes = DssStore.themes;
                    for (var ti = 0; ti < themes.length; ti++) {
                        if (!themes[ti].active || !DssStore.themeMatchesSegment(themes[ti]) || !DssStore.isThemeVisibleOnChart(themes[ti].key)) continue;
                        ctx.beginPath();
                        ctx.lineWidth = 1.4;
                        ctx.strokeStyle = ThemeTokens.themeColors[ti % ThemeTokens.themeColors.length];
                        for (var wi = 0; wi < root.totalW; wi++) {
                            var val = DssStore.componentAt(ti, wi).composite;
                            var px = root.xForBrushWeek(wi, width);
                            var py = (height - 8) - val * (height - 16);
                            if (wi === 0) ctx.moveTo(px, py);
                            else ctx.lineTo(px, py);
                        }
                        ctx.stroke();
                    }
                }
            }

            // Left handle
            Item {
                id: leftHandle
                x: root.xForBrushWeek(DssStore.rangeStartIdx, minimapBox.width) - 8
                y: 0; width: 16; height: minimapBox.height

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 0; width: 2; height: parent.height
                    color: ThemeTokens.accentPrimary
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    width: 8; height: 18; radius: 4
                    color: ThemeTokens.accentPrimary
                    border.color: "#FFFFFF"
                    border.width: 1.5
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.SizeHorCursor
                    onPositionChanged: function(mouse) {
                        if (!pressed) return;
                        var newIdx = root.weekForBrushX(leftHandle.x + mouse.x, minimapBox.width);
                        if (newIdx <= DssStore.rangeEndIdx - 2) DssStore.setRange(newIdx, DssStore.rangeEndIdx);
                    }
                }
            }

            // Right handle
            Item {
                id: rightHandle
                x: root.xForBrushWeek(DssStore.rangeEndIdx, minimapBox.width) - 8
                y: 0; width: 16; height: minimapBox.height

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 0; width: 2; height: parent.height
                    color: ThemeTokens.accentPrimary
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    width: 8; height: 18; radius: 4
                    color: ThemeTokens.accentPrimary
                    border.color: "#FFFFFF"
                    border.width: 1.5
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.SizeHorCursor
                    onPositionChanged: function(mouse) {
                        if (!pressed) return;
                        var newIdx = root.weekForBrushX(rightHandle.x + mouse.x, minimapBox.width);
                        if (newIdx >= DssStore.rangeStartIdx + 2) DssStore.setRange(DssStore.rangeStartIdx, newIdx);
                    }
                }
            }
        }

        // Compact month ticks row
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 6
            Layout.rightMargin: 6

            Repeater {
                model: {
                    var n = DssStore.totalWeeks;
                    if (n <= 0) return [];
                    if (n <= 5) {
                        var arr = [];
                        for (var k = 0; k < n; k++) arr.push(k);
                        return arr;
                    }
                    return [0, Math.floor((n - 1) * 0.25), Math.floor((n - 1) * 0.5), Math.floor((n - 1) * 0.75), n - 1];
                }
                delegate: Text {
                    id: mTick
                    required property int index
                    required property int modelData
                    text: DssStore.monthLabel(mTick.modelData)
                    font.family: ThemeTokens.fontFamily
                    font.pixelSize: 10
                    color: ThemeTokens.textMuted
                    Layout.fillWidth: true
                    horizontalAlignment: mTick.index === 0 ? Text.AlignLeft : (mTick.index === 4 ? Text.AlignRight : Text.AlignHCenter)
                }
            }
        }
    }
}
