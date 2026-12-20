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
            spacing: 14

            Text {
                text: DssStore.t("navSettings")
                font.family: ThemeTokens.fontFamily
                font.pixelSize: 18
                font.weight: Font.Bold
                color: ThemeTokens.textPrimary
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: weightsCol.implicitHeight + 28
                radius: ThemeTokens.radiusMd
                color: ThemeTokens.bgCard
                border.color: ThemeTokens.borderSubtle

                ColumnLayout {
                    id: weightsCol
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: DssStore.t("weightsTitle")
                            font.pixelSize: 14
                            font.weight: Font.Bold
                            color: ThemeTokens.textPrimary
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            readonly property real sumW: DssStore.w1Seasonal + DssStore.w2Momentary + DssStore.w3Sentiment + DssStore.w4Weather
                            text: "∑w = " + sumW.toFixed(2)
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: Math.abs(sumW - 1.0) < 0.02 ? ThemeTokens.positive : ThemeTokens.accentWarm
                        }
                    }

                    WeightSliderRow { label: "w1 · Seasonal";  value: DssStore.w1Seasonal;  onMovedValue: function(v) { DssStore.w1Seasonal = v;  DssStore.dataRevision += 1; DssStore.syncWeightsToBackend(); } }
                    WeightSliderRow { label: "w2 · Momentary"; value: DssStore.w2Momentary; onMovedValue: function(v) { DssStore.w2Momentary = v; DssStore.dataRevision += 1; DssStore.syncWeightsToBackend(); } }
                    WeightSliderRow { label: "w3 · Sentiment"; value: DssStore.w3Sentiment; onMovedValue: function(v) { DssStore.w3Sentiment = v; DssStore.dataRevision += 1; DssStore.syncWeightsToBackend(); } }
                    WeightSliderRow { label: "w4 · Weather";   value: DssStore.w4Weather;   onMovedValue: function(v) { DssStore.w4Weather = v;   DssStore.dataRevision += 1; DssStore.syncWeightsToBackend(); } }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Button { text: DssStore.t("normalizeBtn");    onClicked: DssStore.normalizeWeightsInPlace() }
                        Button { text: DssStore.t("resetWeightsBtn"); onClicked: DssStore.resetDefaultWeights() }
                        Item { Layout.fillWidth: true }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: langCol.implicitHeight + 24
                radius: ThemeTokens.radiusMd
                color: ThemeTokens.bgCard
                border.color: ThemeTokens.borderSubtle

                RowLayout {
                    id: langCol
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    Text {
                        text: DssStore.t("languageTitle")
                        font.pixelSize: 14
                        font.weight: Font.Bold
                        color: ThemeTokens.textPrimary
                        Layout.fillWidth: true
                    }
                    Button {
                        text: "Tiếng Việt (VI)"
                        highlighted: DssStore.lang === "vi"
                        onClicked: { DssStore.lang = "vi"; DssStore.dataRevision += 1; }
                    }
                    Button {
                        text: "English (EN)"
                        highlighted: DssStore.lang === "en"
                        onClicked: { DssStore.lang = "en"; DssStore.dataRevision += 1; }
                    }
                }
            }
        }
    }

    component WeightSliderRow: RowLayout {
        id: sliderRow
        property string label: ""
        property real value: 0.25
        signal movedValue(real v)

        Layout.fillWidth: true
        spacing: 12

        Text {
            text: sliderRow.label
            font.pixelSize: 12
            color: ThemeTokens.textPrimary
            Layout.preferredWidth: 120
        }

        Slider {
            from: 0.0; to: 1.0; stepSize: 0.01
            value: sliderRow.value
            Layout.fillWidth: true
            onMoved: sliderRow.movedValue(Math.round(value * 100) / 100)
        }

        Text {
            text: sliderRow.value.toFixed(2)
            font.pixelSize: 12
            font.weight: Font.Bold
            color: ThemeTokens.textPrimary
            Layout.preferredWidth: 40
            horizontalAlignment: Text.AlignRight
        }
    }
}
