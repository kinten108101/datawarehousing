pragma Singleton
import QtQuick

QtObject {
    // Minimal-text modern Da Lat DSS palette
    readonly property color bgApp: "#F4F3EE"
    readonly property color bgSidebar: "#173027"
    readonly property color bgSidebarHover: "#224236"
    readonly property color bgSidebarActive: "#2B5244"

    readonly property color bgCard: "#FFFFFF"
    readonly property color bgPanel: "#ECECE6"
    readonly property color bgSubtle: "#F8F7F3"
    readonly property color bgPill: "#E8EAE4"
    readonly property color bgPillActive: "#1E3A32"

    readonly property color borderSubtle: "#E0E2DA"
    readonly property color borderStrong: "#C3C7BC"

    readonly property color textPrimary: "#182520"
    readonly property color textSecondary: "#55645D"
    readonly property color textMuted: "#7E8C85"
    readonly property color textSidebar: "#E6ECE9"
    readonly property color textSidebarMuted: "#9AB0A6"
    readonly property color textOnAccent: "#FFFFFF"

    readonly property color accentPrimary: "#1E3A32"
    readonly property color accentSoft: "#E6EFEA"
    readonly property color accentWarm: "#C86D3B"
    readonly property color accentWarmSoft: "#FBF0EA"

    readonly property color positive: "#1F7A52"
    readonly property color positiveSoft: "#E7F4ED"
    readonly property color warning: "#B86B19"
    readonly property color warningSoft: "#FDF3E6"
    readonly property color negative: "#C04838"
    readonly property color negativeSoft: "#FBECE9"

    // Stacked factor colors (Seasonal, Momentary, Sentiment, Weather)
    readonly property color factorSeasonal: "#1E3A32"
    readonly property color factorMomentary: "#C86D3B"
    readonly property color factorSentiment: "#2A6B8F"
    readonly property color factorWeather: "#1F7A52"

    // 4 Da Lat theme curve colors
    readonly property var themeColors: [
        "#1E3A32",
        "#C86D3B",
        "#2A6B8F",
        "#8B5E34"
    ]

    readonly property int radiusSm: 8
    readonly property int radiusMd: 12
    readonly property int radiusLg: 16

    readonly property int sidebarWidth: 172
    readonly property string fontFamily: "Segoe UI"
}
