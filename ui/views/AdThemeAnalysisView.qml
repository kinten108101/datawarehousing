import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"

ScrollView {
    id: root
    clip: true
    contentWidth: availableWidth

    ColumnLayout {
        width: root.availableWidth
        spacing: 0

        ColumnLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 18
            Layout.rightMargin: 18
            Layout.topMargin: 4
            Layout.bottomMargin: 16
            spacing: 10

            TopRecommendationStrip {
                Layout.fillWidth: true
            }

            TrendExplorerCard {
                Layout.fillWidth: true
            }

            SignalMatrixPanel {
                Layout.fillWidth: true
            }

            SimulationBar {
                Layout.fillWidth: true
            }
        }
    }
}
