pragma Singleton
import QtQuick

QtObject {
    id: root

    property string apiBaseUrl: "http://localhost:8000"
    property bool isLoading: false
    property bool backendConnected: false
    property string connectionError: ""
    property int dalatReviewCount: 0
    property int totalKaggleRows: 0
    property int factRowCount: 0
    property string lastWhatIfSync: ""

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
    property int rangeStartIdx: 0
    property int rangeEndIdx: 0
    property int cursorIdx: 0

    property string expandedThemeKey: ""
    property int dataRevision: 0

    // Loaded dynamically from TiDB Cloud via Scala backend (GET /api/dss/ui-bootstrap)
    property var weeks: []
    property var themes: []
    property var events: []

    Component.onCompleted: fetchBootstrap(true)

    function apiRequest(method, path, payload, onSuccess, onError) {
        var xhr = new XMLHttpRequest();
        xhr.open(method, apiBaseUrl + path, true);
        xhr.setRequestHeader("Content-Type", "application/json; charset=utf-8");
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE) return;
            if (xhr.status >= 200 && xhr.status < 300) {
                try {
                    var parsed = xhr.responseText ? JSON.parse(xhr.responseText) : ({});
                    if (onSuccess) onSuccess(parsed);
                } catch (e) {
                    if (onError) onError("JSON parse error: " + e);
                }
            } else {
                var errMsg = "HTTP " + xhr.status;
                try {
                    var errObj = JSON.parse(xhr.responseText);
                    if (errObj && errObj.detail) errMsg = errObj.detail;
                } catch (ignored) {}
                if (onError) onError(errMsg);
            }
        };
        xhr.send(payload !== null && payload !== undefined ? JSON.stringify(payload) : null);
    }

    function applyBootstrapPayload(data) {
        var newWeeks = data.weeks || [];
        var newThemes = data.themes || [];
        var newEvents = data.events || [];

        weeks = newWeeks;
        themes = newThemes;
        events = newEvents;

        if (data.weights) {
            w1Seasonal = Number(data.weights.w1_seasonal || 0.25);
            w2Momentary = Number(data.weights.w2_momentary || 0.30);
            w3Sentiment = Number(data.weights.w3_sentiment || 0.25);
            w4Weather = Number(data.weights.w4_weather || 0.20);
        }

        if (data.meta) {
            dalatReviewCount = Math.round(Number(data.meta.dalat_reviews || 0));
            totalKaggleRows = Math.round(Number(data.meta.total_kaggle_rows || 0));
            factRowCount = Math.round(Number(data.meta.fact_rows || 0));
        }

        if (newWeeks.length > 0) {
            var defaultStart = Math.max(0, newWeeks.length - 8);
            rangeStartIdx = defaultStart;
            rangeEndIdx = newWeeks.length - 1;
            cursorIdx = newWeeks.length - 1;
        } else {
            rangeStartIdx = 0;
            rangeEndIdx = 0;
            cursorIdx = 0;
        }

        backendConnected = true;
        connectionError = "";
        isLoading = false;
        dataRevision += 1;
    }

    function fetchBootstrap(autoEtl) {
        isLoading = true;
        connectionError = "";
        var query = autoEtl ? "?auto_etl=true" : "?auto_etl=false";
        apiRequest(
            "GET",
            "/api/dss/ui-bootstrap" + query,
            null,
            function(data) {
                applyBootstrapPayload(data);
            },
            function(err) {
                isLoading = false;
                backendConnected = false;
                connectionError = err;
                dataRevision += 1;
            }
        );
    }

    function runEtlAndReload() {
        isLoading = true;
        connectionError = "";
        apiRequest(
            "POST",
            "/api/etl/run",
            ({}),
            function() {
                fetchBootstrap(false);
            },
            function(err) {
                isLoading = false;
                backendConnected = false;
                connectionError = err;
                dataRevision += 1;
            }
        );
    }

    function syncWhatIfQuery() {
        if (!backendConnected || weeks.length === 0) return;
        var nw = normalizedWeights();
        var sDate = (rangeStartIdx >= 0 && rangeStartIdx < weeks.length) ? weeks[rangeStartIdx].startDate : null;
        var eDate = (rangeEndIdx >= 0 && rangeEndIdx < weeks.length) ? weeks[rangeEndIdx].endDate : null;
        apiRequest(
            "POST",
            "/api/dss/what-if",
            {
                start_date: sDate,
                end_date: eDate,
                segment_code: selectedSegment,
                w1_seasonal: nw.w1,
                w2_momentary: nw.w2,
                w3_sentiment: nw.w3,
                w4_weather: nw.w4,
                sim_force_rain: simForceRain,
                sim_cold_snap: simColdSnap,
                sim_holiday_peak: simHolidayPeak,
                sim_momentary_boost: simMomentaryBoost
            },
            function(res) {
                if (res && res.top_themes && res.top_themes.length > 0) {
                    lastWhatIfSync = res.top_themes[0].theme_code + ":" + Math.round(res.top_themes[0].simulated_score * 100);
                }
            },
            function(err) {
                connectionError = err;
            }
        );
    }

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
        "savedMsg":        { vi: "Đã cập nhật TiDB",   en: "Saved to TiDB" },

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

    function syncWeightsToBackend() {
        if (!backendConnected) return;
        var nw = normalizedWeights();
        apiRequest(
            "PUT",
            "/api/dss/weights",
            {
                profile_name: "balanced",
                w1_seasonal: nw.w1,
                w2_momentary: nw.w2,
                w3_sentiment: nw.w3,
                w4_weather: nw.w4
            },
            function() { syncWhatIfQuery(); },
            function(err) { connectionError = err; }
        );
    }

    function normalizeWeightsInPlace() {
        var nw = normalizedWeights();
        w1Seasonal = Math.round(nw.w1 * 100) / 100;
        w2Momentary = Math.round(nw.w2 * 100) / 100;
        w3Sentiment = Math.round(nw.w3 * 100) / 100;
        w4Weather = Math.max(0, Math.round((1.0 - w1Seasonal - w2Momentary - w3Sentiment) * 100) / 100);
        dataRevision += 1;
        syncWeightsToBackend();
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
        syncWhatIfQuery();
    }

    function resetDefaultWeights() {
        applyWeightPreset("balanced");
        syncWeightsToBackend();
    }

    function applyRangePreset(kind) {
        if (totalWeeks === 0) return;
        if (kind === "4W") {
            setRange(Math.max(0, cursorIdx - 3), cursorIdx);
        } else if (kind === "8W") {
            setRange(Math.max(0, cursorIdx - 7), cursorIdx);
        } else if (kind === "Season") {
            setRange(Math.min(2, Math.max(0, totalWeeks - 1)), totalWeeks - 1);
        } else {
            setRange(0, totalWeeks - 1);
        }
    }

    function componentAt(themeIdx, weekIdx) {
        if (themeIdx < 0 || themeIdx >= themes.length || weeks.length === 0) {
            return { seasonal: 0, momentary: 0, sentiment: 0, weather: 0, composite: 0 };
        }
        var th = themes[themeIdx];
        if (!th.seasonal || weekIdx < 0 || weekIdx >= th.seasonal.length) {
            return { seasonal: 0, momentary: 0, sentiment: 0, weather: 0, composite: 0 };
        }
        var seasonal = th.seasonal[weekIdx];
        var momentary = th.momentary[weekIdx];
        var sentiment = th.sentiment[weekIdx];
        var weather = th.weather[weekIdx];

        for (var e = 0; e < events.length; e++) {
            var ev = events[e];
            if (ev.enabled && ev.themeKey === th.key) {
                var parts = ev.dateRange.split(" - ");
                if (parts.length === 2 && weekIdx < weeks.length) {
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
        if (weeks.length === 0) return "peak";
        var prevIdx = Math.max(0, weekIdx - 1);
        var mNow = componentAt(themeIdx, weekIdx).momentary;
        var mPrev = componentAt(themeIdx, prevIdx).momentary;
        var diff = mNow - mPrev;
        if (diff >= 0.015) return "rising";
        if (diff <= -0.015) return "cooling";
        return "peak";
    }

    function sparklineForTheme(themeIdx) {
        var arr = [];
        if (weeks.length === 0) return arr;
        for (var wi = rangeStartIdx; wi <= rangeEndIdx; wi++) {
            arr.push(componentAt(themeIdx, wi).composite);
        }
        return arr;
    }

    function rankedThemesAtCursor() {
        var list = [];
        if (weeks.length === 0 || themes.length === 0) return list;
        for (var i = 0; i < themes.length; i++) {
            var th = themes[i];
            if (!th.active || !themeMatchesSegment(th)) continue;
            var cNow = componentAt(i, cursorIdx);
            var prev = Math.max(0, cursorIdx - 1);
            var cPrev = componentAt(i, prev);
            var sentPct = ((cNow.sentiment - cPrev.sentiment) / Math.max(0.01, cPrev.sentiment)) * 100.0;
            var weathPct = ((cNow.weather - cPrev.weather) / Math.max(0.01, cPrev.weather)) * 100.0;
            var scoreDelta = (cNow.composite - cPrev.composite) * 100.0;
            var mentions = Math.round(th.mentionBase);
            var posRatio = Math.round(clamp01(th.posRatioBase) * 100);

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
                posRatio: posRatio,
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
        if (totalWeeks === 0) return;
        var minSpan = Math.min(2, totalWeeks - 1);
        var s = Math.max(0, Math.min(totalWeeks - 1 - minSpan, startIdx));
        var e = Math.max(s + minSpan, Math.min(totalWeeks - 1, endIdx));
        rangeStartIdx = s;
        rangeEndIdx = e;
        if (cursorIdx < s) cursorIdx = s;
        if (cursorIdx > e) cursorIdx = e;
        dataRevision += 1;
        syncWhatIfQuery();
    }

    function setCursor(idx) {
        if (totalWeeks === 0) return;
        cursorIdx = Math.max(rangeStartIdx, Math.min(rangeEndIdx, idx));
        dataRevision += 1;
    }

    function resetSimulations() {
        simForceRain = false;
        simColdSnap = false;
        simHolidayPeak = false;
        simMomentaryBoost = false;
        applyWeightPreset("balanced");
        syncWeightsToBackend();
    }

    function applyFeedbackFromTop() {
        var ranked = rankedThemesAtCursor();
        var topCodes = [];
        for (var i = 0; i < Math.min(3, ranked.length); i++) {
            topCodes.push(ranked[i].key);
        }
        var nw = normalizedWeights();
        if (!backendConnected) {
            w2Momentary = Math.round(Math.min(0.45, w2Momentary + 0.02) * 100) / 100;
            normalizeWeightsInPlace();
            feedbackToast = t("savedMsg");
            dataRevision += 1;
            return;
        }
        apiRequest(
            "POST",
            "/api/dss/feedback",
            {
                chosen_themes: topCodes,
                w1_seasonal: nw.w1,
                w2_momentary: nw.w2,
                w3_sentiment: nw.w3,
                w4_weather: nw.w4,
                notes: "Applied from Qt DSS Brief",
                auto_boost_momentary: true
            },
            function(res) {
                if (res && res.updated_balanced_weights) {
                    w1Seasonal = Number(res.updated_balanced_weights.w1);
                    w2Momentary = Number(res.updated_balanced_weights.w2);
                    w3Sentiment = Number(res.updated_balanced_weights.w3);
                    w4Weather = Number(res.updated_balanced_weights.w4);
                }
                feedbackToast = t("savedMsg");
                dataRevision += 1;
            },
            function(err) {
                connectionError = err;
            }
        );
    }

    function toggleThemeActive(idx) {
        if (idx < 0 || idx >= themes.length) return;
        var copy = themes.slice();
        var item = Object.assign({}, copy[idx]);
        item.active = !item.active;
        copy[idx] = item;
        themes = copy;
        dataRevision += 1;

        if (backendConnected) {
            apiRequest(
                "PATCH",
                "/api/dss/themes/" + encodeURIComponent(item.key) + "/toggle",
                null,
                function() { syncWhatIfQuery(); },
                function(err) { connectionError = err; }
            );
        }
    }

    function addBaseTheme(nameVi, nameEn, keywords, segmentId, isOutdoor, rainSens) {
        var slugBase = nameVi.toLowerCase().replace(/[^a-z0-9]+/g, "_").replace(/^_+|_+$/g, "");
        if (!slugBase) slugBase = "custom";
        var code = slugBase + "_" + (themes.length + 1);
        isLoading = true;
        apiRequest(
            "POST",
            "/api/dss/themes",
            {
                theme_code: code,
                theme_name: nameVi,
                theme_category: "Custom",
                primary_keywords: keywords || nameVi,
                is_outdoor: isOutdoor,
                ideal_temp_min_c: 13.0,
                ideal_temp_max_c: 22.0,
                rain_sensitivity: rainSens >= 0.7 ? "high" : (rainSens >= 0.4 ? "medium" : "low")
            },
            function() {
                fetchBootstrap(false);
            },
            function(err) {
                isLoading = false;
                connectionError = err;
            }
        );
    }

    function toggleEventEnabled(idx) {
        if (idx < 0 || idx >= events.length) return;
        var copy = events.slice();
        var item = Object.assign({}, copy[idx]);
        item.enabled = !item.enabled;
        copy[idx] = item;
        events = copy;
        dataRevision += 1;

        if (backendConnected) {
            apiRequest(
                "PATCH",
                "/api/dss/events/" + encodeURIComponent(item.id) + "/toggle",
                null,
                function() {},
                function(err) { connectionError = err; }
            );
        }
    }

    function toIsoDate(mmdd) {
        var parts = mmdd.trim().split(".");
        if (parts.length !== 2) return "2026-12-01";
        var m = parts[0].padStart(2, "0");
        var d = parts[1].padStart(2, "0");
        var y = (m === "01" || m === "02") ? "2027" : "2026";
        return y + "-" + m + "-" + d;
    }

    function addEvent(nameVi, nameEn, dateRange, boostVal, themeKey) {
        var parts = dateRange.split("-");
        var sd = parts.length >= 1 ? toIsoDate(parts[0]) : "2026-12-01";
        var ed = parts.length >= 2 ? toIsoDate(parts[1]) : sd;
        var evCode = "ev_" + (events.length + 1) + "_" + Date.now().toString().slice(-4);
        apiRequest(
            "POST",
            "/api/dss/events",
            {
                event_code: evCode,
                event_name: nameVi,
                start_date: sd,
                end_date: ed,
                boost: boostVal,
                theme_code: themeKey
            },
            function() {
                fetchBootstrap(false);
            },
            function(err) {
                connectionError = err;
            }
        );
    }
}
