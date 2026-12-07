pragma Singleton
import QtQuick

QtObject {
    id: root

    property string lang: "vi"
    property string activeView: "ad_analysis"
    property string selectedSegment: "all" // "all" | "teenagers" | "adults" | "families"
    property string weightPreset: "balanced" // "balanced" | "viral" | "safe"

    property real w1Seasonal: 0.25
    property real w2Momentary: 0.30
    property real w3Sentiment: 0.25
    property real w4Weather: 0.20

    property bool simForceRain: false
    property bool simColdSnap: false
    property bool simHolidayPeak: false
    property bool simMomentaryBoost: false

    // Per-theme visibility map on chart legend pills
    property var hiddenThemes: ({})

    property bool reportModalOpen: false
    property string feedbackToast: ""

    property int totalWeeks: weeks.length
    property int rangeStartIdx: 4
    property int rangeEndIdx: 17
    property int cursorIdx: 14

    property string expandedThemeKey: ""
    property int dataRevision: 0

    readonly property var weeks: [
        { code: "10.01", monthVi: "T10", monthEn: "Oct", tempC: 19.5, precipMm: 14.2 },
        { code: "10.08", monthVi: "T10", monthEn: "Oct", tempC: 19.0, precipMm: 11.8 },
        { code: "10.15", monthVi: "T10", monthEn: "Oct", tempC: 18.4, precipMm: 8.5  },
        { code: "10.22", monthVi: "T10", monthEn: "Oct", tempC: 18.1, precipMm: 6.0  },
        { code: "11.01", monthVi: "T11", monthEn: "Nov", tempC: 17.6, precipMm: 4.1  },
        { code: "11.08", monthVi: "T11", monthEn: "Nov", tempC: 17.2, precipMm: 2.3  },
        { code: "11.15", monthVi: "T11", monthEn: "Nov", tempC: 16.8, precipMm: 1.5  },
        { code: "11.22", monthVi: "T11", monthEn: "Nov", tempC: 16.5, precipMm: 1.0  },
        { code: "12.01", monthVi: "T12", monthEn: "Dec", tempC: 15.9, precipMm: 0.8  },
        { code: "12.08", monthVi: "T12", monthEn: "Dec", tempC: 15.4, precipMm: 0.4  },
        { code: "12.15", monthVi: "T12", monthEn: "Dec", tempC: 14.8, precipMm: 0.2  },
        { code: "12.22", monthVi: "T12", monthEn: "Dec", tempC: 14.3, precipMm: 0.5  },
        { code: "01.01", monthVi: "T1",  monthEn: "Jan", tempC: 14.5, precipMm: 0.3  },
        { code: "01.08", monthVi: "T1",  monthEn: "Jan", tempC: 14.9, precipMm: 0.6  },
        { code: "01.15", monthVi: "T1",  monthEn: "Jan", tempC: 15.2, precipMm: 0.2  },
        { code: "01.22", monthVi: "T1",  monthEn: "Jan", tempC: 15.8, precipMm: 0.4  },
        { code: "02.01", monthVi: "T2",  monthEn: "Feb", tempC: 16.4, precipMm: 0.5  },
        { code: "02.08", monthVi: "T2",  monthEn: "Feb", tempC: 16.9, precipMm: 0.7  },
        { code: "02.15", monthVi: "T2",  monthEn: "Feb", tempC: 17.5, precipMm: 1.1  },
        { code: "02.22", monthVi: "T2",  monthEn: "Feb", tempC: 18.0, precipMm: 1.4  }
    ]

    property var themes: [
        {
            key: "cloud_glamping",
            nameVi: "Săn mây & Glamping",
            nameEn: "Cloud Glamping",
            keywords: "săn mây đa phú, glamping, cắm trại thông",
            segmentId: "teenagers",
            segmentVi: "Giới trẻ",
            segmentEn: "Teens",
            isOutdoor: true,
            rainSensitivity: 0.85,
            mentionBase: 1420,
            posRatioBase: 0.86,
            active: true,
            seasonal:  [0.42,0.45,0.50,0.55,0.62,0.66,0.70,0.72,0.76,0.80,0.84,0.88,0.85,0.82,0.86,0.83,0.78,0.75,0.70,0.66],
            momentary: [0.35,0.38,0.44,0.49,0.56,0.61,0.68,0.74,0.72,0.78,0.85,0.92,0.88,0.80,0.89,0.84,0.76,0.70,0.62,0.55],
            sentiment: [0.68,0.69,0.71,0.73,0.75,0.77,0.79,0.78,0.80,0.83,0.86,0.89,0.87,0.85,0.91,0.88,0.84,0.82,0.80,0.78],
            weather:   [0.45,0.48,0.54,0.62,0.70,0.76,0.82,0.86,0.90,0.92,0.95,0.94,0.93,0.90,0.95,0.92,0.88,0.85,0.80,0.76]
        },
        {
            key: "flower_checkin",
            nameVi: "Mùa hoa & Check-in",
            nameEn: "Seasonal Blooms",
            keywords: "hoa dã quỳ, mai anh đào, đồi cỏ hồng",
            segmentId: "families",
            segmentVi: "Gia đình",
            segmentEn: "Families",
            isOutdoor: true,
            rainSensitivity: 0.65,
            mentionBase: 1850,
            posRatioBase: 0.84,
            active: true,
            seasonal:  [0.58,0.64,0.72,0.79,0.85,0.88,0.84,0.78,0.72,0.68,0.66,0.70,0.78,0.84,0.88,0.86,0.80,0.74,0.66,0.58],
            momentary: [0.52,0.60,0.74,0.82,0.89,0.91,0.80,0.70,0.60,0.55,0.58,0.66,0.77,0.86,0.90,0.84,0.75,0.64,0.54,0.46],
            sentiment: [0.74,0.75,0.78,0.81,0.84,0.85,0.82,0.79,0.76,0.75,0.77,0.79,0.82,0.85,0.86,0.84,0.81,0.78,0.75,0.73],
            weather:   [0.52,0.56,0.61,0.68,0.74,0.80,0.85,0.88,0.90,0.91,0.93,0.92,0.91,0.89,0.92,0.90,0.86,0.82,0.78,0.74]
        },
        {
            key: "hilltop_cafe",
            nameVi: "Cafe view đồi",
            nameEn: "Hilltop Cafe",
            keywords: "cafe rừng thông, tiệm bánh, săn hoàng hôn",
            segmentId: "adults",
            segmentVi: "Người lớn",
            segmentEn: "Adults",
            isOutdoor: false,
            rainSensitivity: 0.25,
            mentionBase: 1180,
            posRatioBase: 0.89,
            active: true,
            seasonal:  [0.62,0.63,0.65,0.66,0.68,0.70,0.71,0.73,0.75,0.77,0.79,0.80,0.78,0.76,0.75,0.74,0.72,0.70,0.68,0.66],
            momentary: [0.55,0.57,0.59,0.61,0.63,0.65,0.66,0.68,0.72,0.74,0.76,0.79,0.75,0.72,0.73,0.71,0.68,0.66,0.64,0.62],
            sentiment: [0.78,0.79,0.79,0.80,0.81,0.81,0.82,0.82,0.83,0.84,0.84,0.85,0.84,0.83,0.84,0.83,0.82,0.81,0.80,0.80],
            weather:   [0.74,0.75,0.76,0.78,0.80,0.82,0.84,0.85,0.86,0.87,0.88,0.87,0.86,0.85,0.86,0.85,0.83,0.82,0.80,0.78]
        },
        {
            key: "night_hotpot",
            nameVi: "Lẩu gà & Chợ đêm",
            nameEn: "Hotpot & Market",
            keywords: "lẩu gà lá é, chợ đêm, ẩm thực lạnh",
            segmentId: "families",
            segmentVi: "Gia đình",
            segmentEn: "Families",
            isOutdoor: false,
            rainSensitivity: 0.12,
            mentionBase: 1620,
            posRatioBase: 0.81,
            active: true,
            seasonal:  [0.54,0.56,0.58,0.60,0.63,0.66,0.69,0.72,0.76,0.80,0.83,0.85,0.82,0.79,0.78,0.75,0.71,0.68,0.64,0.60],
            momentary: [0.48,0.50,0.53,0.56,0.60,0.64,0.68,0.71,0.75,0.79,0.82,0.84,0.80,0.76,0.75,0.72,0.67,0.63,0.59,0.55],
            sentiment: [0.72,0.73,0.74,0.74,0.75,0.76,0.77,0.78,0.79,0.80,0.81,0.82,0.80,0.79,0.78,0.77,0.76,0.75,0.74,0.73],
            weather:   [0.70,0.72,0.73,0.75,0.78,0.80,0.82,0.84,0.88,0.90,0.92,0.93,0.91,0.89,0.88,0.86,0.83,0.80,0.77,0.74]
        }
    ]

    property var events: [
        {
            id: "ev_daquy",
            nameVi: "Hoa Dã Quỳ & Cỏ Hồng",
            nameEn: "Wild Sunflower Peak",
            dateRange: "11.01 - 11.22",
            boost: 0.18,
            themeKey: "flower_checkin",
            enabled: true
        },
        {
            id: "ev_festival",
            nameVi: "Festival Hoa & Noel",
            nameEn: "Flower Fest & Xmas",
            dateRange: "12.15 - 01.01",
            boost: 0.22,
            themeKey: "cloud_glamping",
            enabled: true
        },
        {
            id: "ev_cherry",
            nameVi: "Mai Anh Đào",
            nameEn: "Cherry Blossom",
            dateRange: "01.08 - 02.01",
            boost: 0.20,
            themeKey: "flower_checkin",
            enabled: true
        }
    ]

    // Minimal-text dictionary (1-3 words per label, no explanatory prose)
    readonly property var dict: ({
        "appTitle":        { vi: "Đà Lạt DSS",         en: "Đà Lạt DSS" },
        "navAdAnalysis":   { vi: "Phân tích",          en: "Analysis" },
        "navBaseCatalog":  { vi: "Chủ đề",             en: "Themes" },
        "navEventCatalog": { vi: "Sự kiện",            en: "Events" },
        "navSettings":     { vi: "Cài đặt",            en: "Settings" },

        "segAll":          { vi: "Tất cả",             en: "All" },
        "segTeenagers":    { vi: "Giới trẻ",           en: "Teens" },
        "segAdults":       { vi: "Người lớn",          en: "Adults" },
        "segFamilies":     { vi: "Gia đình",           en: "Families" },
        "exportBrief":     { vi: "Brief",              en: "Brief" },

        "freshRising":     { vi: "▲ Lên",              en: "▲ Rising" },
        "freshPeak":       { vi: "● Đỉnh",             en: "● Peak" },
        "freshCooling":    { vi: "▼ Giảm",             en: "▼ Cooling" },

        "trendTitle":      { vi: "Xu hướng & Khung thời gian", en: "Trend & Window" },
        "matrixTitle":     { vi: "Phân rã tín hiệu",   en: "Signal Matrix" },
        "colTheme":        { vi: "Chủ đề",             en: "Theme" },
        "colSegment":      { vi: "Nhóm",               en: "Segment" },
        "colMix":          { vi: "S · M · Sent · W",   en: "S · M · Sent · W" },
        "colSent":         { vi: "Sent Δ",             en: "Sent Δ" },
        "colWeath":        { vi: "Weather",            en: "Weather" },
        "colScore":        { vi: "Điểm",               en: "Score" },

        "simRain":         { vi: "🌧 Mưa",             en: "🌧 Rain" },
        "simCold":         { vi: "❄ <14°C",            en: "❄ <14°C" },
        "simHoliday":      { vi: "🎉 Lễ hội",          en: "🎉 Holiday" },
        "simViral":        { vi: "⚡ Viral",            en: "⚡ Viral" },
        "presetBal":       { vi: "Cân bằng",           en: "Balanced" },
        "presetViral":     { vi: "Tức thời",           en: "Viral" },
        "presetSafe":      { vi: "An toàn",            en: "Safe" },
        "backupLabel":     { vi: "Dự phòng",           en: "Backup" },
        "reset":           { vi: "Đặt lại",            en: "Reset" },

        "reportTitle":     { vi: "Campaign Brief",     en: "Campaign Brief" },
        "roleManager":     { vi: "Manager",            en: "Manager" },
        "roleContent":     { vi: "Content",            en: "Content" },
        "rolePartner":     { vi: "Partners",           en: "Partners" },
        "copyBtn":         { vi: "Copy",               en: "Copy" },
        "feedbackBtn":     { vi: "Lưu Feedback",       en: "Apply Feedback" },
        "closeBtn":        { vi: "Đóng",               en: "Close" },
        "copiedMsg":       { vi: "Đã copy",            en: "Copied" },
        "savedMsg":        { vi: "Đã cập nhật",        en: "Updated" },

        "addTheme":        { vi: "+ Chủ đề",           en: "+ Theme" },
        "themeName":       { vi: "Chủ đề",             en: "Theme" },
        "keywords":        { vi: "Từ khóa",            en: "Keywords" },
        "segment":         { vi: "Nhóm",               en: "Segment" },
        "outdoor":         { vi: "Ngoài trời",         en: "Outdoor" },
        "rainSens":        { vi: "Nhạy mưa",           en: "Rain" },
        "status":          { vi: "Trạng thái",         en: "Status" },
        "active":          { vi: "Bật",                en: "Active" },
        "paused":          { vi: "Tắt",                en: "Paused" },

        "addEvent":        { vi: "+ Sự kiện",          en: "+ Event" },
        "eventName":       { vi: "Sự kiện",            en: "Event" },
        "linkedTheme":     { vi: "Chủ đề",             en: "Theme" },

        "weightsTitle":    { vi: "Trọng số w1..w4",    en: "Weights w1..w4" },
        "normalizeBtn":    { vi: "Chuẩn hóa = 1.0",    en: "Normalize = 1.0" },
        "resetWeightsBtn": { vi: "Mặc định",           en: "Default" },
        "languageTitle":   { vi: "Ngôn ngữ",           en: "Language" }
    })

    function t(key) {
        var entry = dict[key];
        if (!entry) return key;
        return lang === "en" ? entry.en : entry.vi;
    }

    function themeDisplayName(themeObj) {
        return lang === "en" ? themeObj.nameEn : themeObj.nameVi;
    }

    function themeSegmentName(themeObj) {
        return lang === "en" ? themeObj.segmentEn : themeObj.segmentVi;
    }

    function themeMatchesSegment(themeObj) {
        if (selectedSegment === "all") return true;
        return themeObj.segmentId === selectedSegment;
    }

    function isThemeVisibleOnChart(themeKey) {
        return !hiddenThemes[themeKey];
    }

    function toggleThemeChartVisibility(themeKey) {
        var copy = Object.assign({}, hiddenThemes);
        copy[themeKey] = !copy[themeKey];
        hiddenThemes = copy;
        dataRevision += 1;
    }

    function weekLabel(idx) {
        if (idx < 0 || idx >= weeks.length) return "";
        return weeks[idx].code;
    }

    function monthLabel(idx) {
        if (idx < 0 || idx >= weeks.length) return "";
        return lang === "en" ? weeks[idx].monthEn : weeks[idx].monthVi;
    }

    function clamp01(v) {
        return Math.max(0.0, Math.min(1.0, v));
    }

    function normalizedWeights() {
        var s = w1Seasonal + w2Momentary + w3Sentiment + w4Weather;
        if (s <= 0.0001) return { w1: 0.25, w2: 0.25, w3: 0.25, w4: 0.25 };
        return {
            w1: w1Seasonal / s,
            w2: w2Momentary / s,
            w3: w3Sentiment / s,
            w4: w4Weather / s
        };
    }

    function normalizeWeightsInPlace() {
        var nw = normalizedWeights();
        w1Seasonal = Math.round(nw.w1 * 100) / 100;
        w2Momentary = Math.round(nw.w2 * 100) / 100;
        w3Sentiment = Math.round(nw.w3 * 100) / 100;
        w4Weather = Math.max(0, Math.round((1.0 - w1Seasonal - w2Momentary - w3Sentiment) * 100) / 100);
        dataRevision += 1;
    }

    function applyWeightPreset(preset) {
        weightPreset = preset;
        if (preset === "viral") {
            w1Seasonal = 0.15; w2Momentary = 0.45; w3Sentiment = 0.25; w4Weather = 0.15;
        } else if (preset === "safe") {
            w1Seasonal = 0.30; w2Momentary = 0.15; w3Sentiment = 0.20; w4Weather = 0.35;
        } else {
            w1Seasonal = 0.25; w2Momentary = 0.30; w3Sentiment = 0.25; w4Weather = 0.20;
        }
        dataRevision += 1;
    }

    function resetDefaultWeights() {
        applyWeightPreset("balanced");
    }

    function applyRangePreset(kind) {
        if (kind === "4W") {
            setRange(Math.max(0, cursorIdx - 2), Math.min(totalWeeks - 1, cursorIdx + 2));
        } else if (kind === "8W") {
            setRange(Math.max(0, cursorIdx - 4), Math.min(totalWeeks - 1, cursorIdx + 3));
        } else if (kind === "Season") {
            setRange(4, 17);
        } else {
            setRange(0, totalWeeks - 1);
        }
    }

    function componentAt(themeIdx, weekIdx) {
        var th = themes[themeIdx];
        var seasonal = th.seasonal[weekIdx];
        var momentary = th.momentary[weekIdx];
        var sentiment = th.sentiment[weekIdx];
        var weather = th.weather[weekIdx];

        for (var e = 0; e < events.length; e++) {
            var ev = events[e];
            if (ev.enabled && ev.themeKey === th.key) {
                var parts = ev.dateRange.split(" - ");
                if (parts.length === 2) {
                    var code = weeks[weekIdx].code;
                    if (code >= parts[0] && code <= parts[1]) {
                        momentary = clamp01(momentary + ev.boost * 0.45);
                    }
                }
            }
        }

        if (simHolidayPeak) seasonal = clamp01(seasonal + 0.14);
        if (simMomentaryBoost) momentary = clamp01(momentary * 1.22);
        if (simForceRain) {
            weather = th.isOutdoor
                ? clamp01(weather - th.rainSensitivity * 0.55)
                : clamp01(weather + 0.14);
        }
        if (simColdSnap) {
            if (th.key === "night_hotpot" || th.key === "hilltop_cafe") {
                weather = clamp01(weather + 0.12);
                momentary = clamp01(momentary + 0.08);
            } else if (th.key === "cloud_glamping") {
                weather = clamp01(weather - 0.10);
            }
        }

        var nw = normalizedWeights();
        var composite = clamp01(
            nw.w1 * seasonal +
            nw.w2 * momentary +
            nw.w3 * sentiment +
            nw.w4 * weather
        );

        return {
            seasonal: seasonal,
            momentary: momentary,
            sentiment: sentiment,
            weather: weather,
            composite: composite
        };
    }

    function freshnessStatus(themeIdx, weekIdx) {
        var prevIdx = Math.max(0, weekIdx - 1);
        var mNow = componentAt(themeIdx, weekIdx).momentary;
        var mPrev = componentAt(themeIdx, prevIdx).momentary;
        var diff = mNow - mPrev;
        if (diff >= 0.025) return "rising";
        if (diff <= -0.025) return "cooling";
        return "peak";
    }

    function sparklineForTheme(themeIdx) {
        var arr = [];
        for (var wi = rangeStartIdx; wi <= rangeEndIdx; wi++) {
            arr.push(componentAt(themeIdx, wi).composite);
        }
        return arr;
    }

    function rankedThemesAtCursor() {
        var list = [];
        for (var i = 0; i < themes.length; i++) {
            var th = themes[i];
            if (!th.active || !themeMatchesSegment(th)) continue;
            var cNow = componentAt(i, cursorIdx);
            var prev = Math.max(0, cursorIdx - 1);
            var cPrev = componentAt(i, prev);
            var sentPct = ((cNow.sentiment - cPrev.sentiment) / Math.max(0.01, cPrev.sentiment)) * 100.0;
            var weathPct = ((cNow.weather - cPrev.weather) / Math.max(0.01, cPrev.weather)) * 100.0;
            var scoreDelta = (cNow.composite - cPrev.composite) * 100.0;
            var mentions = Math.round(th.mentionBase * (0.75 + cNow.momentary * 0.6));
            var posRatio = Math.round((th.posRatioBase + (cNow.sentiment - 0.80) * 0.25) * 100);

            list.push({
                themeIdx: i,
                key: th.key,
                name: themeDisplayName(th),
                keywords: th.keywords,
                segment: themeSegmentName(th),
                isOutdoor: th.isOutdoor,
                color: ThemeTokens.themeColors[i % ThemeTokens.themeColors.length],
                composite: cNow.composite,
                scoreDelta: scoreDelta,
                seasonal: cNow.seasonal,
                momentary: cNow.momentary,
                sentiment: cNow.sentiment,
                weather: cNow.weather,
                sentPct: sentPct,
                weathPct: weathPct,
                freshness: freshnessStatus(i, cursorIdx),
                mentions: mentions,
                posRatio: Math.min(98, Math.max(60, posRatio)),
                spark: sparklineForTheme(i)
            });
        }
        list.sort(function(a, b) { return b.composite - a.composite; });
        return list;
    }

    function backupRecommendation() {
        var ranked = rankedThemesAtCursor();
        for (var i = 0; i < ranked.length; i++) {
            if (!ranked[i].isOutdoor) return ranked[i];
        }
        return ranked.length > 0 ? ranked[ranked.length - 1] : null;
    }

    function setRange(startIdx, endIdx) {
        var s = Math.max(0, Math.min(totalWeeks - 3, startIdx));
        var e = Math.max(s + 2, Math.min(totalWeeks - 1, endIdx));
        rangeStartIdx = s;
        rangeEndIdx = e;
        if (cursorIdx < s) cursorIdx = s;
        if (cursorIdx > e) cursorIdx = e;
        dataRevision += 1;
    }

    function setCursor(idx) {
        cursorIdx = Math.max(rangeStartIdx, Math.min(rangeEndIdx, idx));
        dataRevision += 1;
    }

    function resetSimulations() {
        simForceRain = false;
        simColdSnap = false;
        simHolidayPeak = false;
        simMomentaryBoost = false;
        applyWeightPreset("balanced");
    }

    function applyFeedbackFromTop() {
        w2Momentary = Math.round(Math.min(0.45, w2Momentary + 0.02) * 100) / 100;
        normalizeWeightsInPlace();
        feedbackToast = t("savedMsg");
        dataRevision += 1;
    }

    function toggleThemeActive(idx) {
        var copy = themes.slice();
        var item = Object.assign({}, copy[idx]);
        item.active = !item.active;
        copy[idx] = item;
        themes = copy;
        dataRevision += 1;
    }

    function addBaseTheme(nameVi, nameEn, keywords, segmentId, isOutdoor, rainSens) {
        var n = themes.length;
        var baseSeq = [0.50,0.52,0.55,0.58,0.61,0.63,0.66,0.68,0.71,0.74,0.76,0.78,0.75,0.73,0.76,0.74,0.70,0.68,0.64,0.60];
        var segMap = {
            "teenagers": { vi: "Giới trẻ", en: "Teens" },
            "adults":    { vi: "Người lớn", en: "Adults" },
            "families":  { vi: "Gia đình", en: "Families" }
        };
        var seg = segMap[segmentId] || segMap["adults"];
        var newItem = {
            key: "custom_" + (n + 1),
            nameVi: nameVi,
            nameEn: nameEn || nameVi,
            keywords: keywords,
            segmentId: segmentId || "adults",
            segmentVi: seg.vi,
            segmentEn: seg.en,
            isOutdoor: isOutdoor,
            rainSensitivity: rainSens,
            mentionBase: 980,
            posRatioBase: 0.82,
            active: true,
            seasonal: baseSeq.slice(),
            momentary: baseSeq.map(function(v) { return clamp01(v - 0.04); }),
            sentiment: baseSeq.map(function(v) { return clamp01(v + 0.08); }),
            weather: baseSeq.map(function(v) { return clamp01(v + 0.05); })
        };
        var copy = themes.slice();
        copy.push(newItem);
        themes = copy;
        dataRevision += 1;
    }

    function toggleEventEnabled(idx) {
        var copy = events.slice();
        var item = Object.assign({}, copy[idx]);
        item.enabled = !item.enabled;
        copy[idx] = item;
        events = copy;
        dataRevision += 1;
    }

    function addEvent(nameVi, nameEn, dateRange, boostVal, themeKey) {
        var copy = events.slice();
        copy.push({
            id: "ev_" + (copy.length + 1),
            nameVi: nameVi,
            nameEn: nameEn || nameVi,
            dateRange: dateRange,
            boost: boostVal,
            themeKey: themeKey,
            enabled: true
        });
        events = copy;
        dataRevision += 1;
    }
}
