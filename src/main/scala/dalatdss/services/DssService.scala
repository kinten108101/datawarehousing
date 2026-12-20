package dalatdss.services

import dalatdss.config.AppConfig
import dalatdss.db.Database
import dalatdss.util.DemoLog

import java.sql.{Date as SqlDate, PreparedStatement, ResultSet, ResultSetMetaData}
import java.time.LocalDate
import java.time.format.DateTimeFormatter
import scala.collection.mutable.ArrayBuffer
import scala.util.Using

object DssService:

  private def rsToJsonArray(rs: ResultSet): ujson.Arr =
    val meta: ResultSetMetaData = rs.getMetaData
    val colCount = meta.getColumnCount
    val rows = ArrayBuffer.empty[ujson.Obj]
    while rs.next() do
      val obj = ujson.Obj()
      for i <- 1 to colCount do
        val name = meta.getColumnLabel(i)
        val rawVal = rs.getObject(i)
        val jsonVal: ujson.Value = rawVal match
          case null                    => ujson.Null
          case b: java.lang.Boolean    => ujson.Bool(b)
          case n: java.math.BigDecimal => ujson.Num(n.doubleValue())
          case n: java.lang.Number     => ujson.Num(n.doubleValue())
          case other                   => ujson.Str(other.toString)
        obj(name) = jsonVal
      rows += obj
    ujson.Arr.from(rows)

  private def queryJson(sql: String, bind: PreparedStatement => Unit = _ => ()): ujson.Arr =
    Database.withConnection { conn =>
      Using.resource(conn.prepareStatement(sql)) { ps =>
        bind(ps)
        Using.resource(ps.executeQuery())(rsToJsonArray)
      }
    }

  private def normalizeWeights(w1: Double, w2: Double, w3: Double, w4: Double): (Double, Double, Double, Double) =
    val sum = w1 + w2 + w3 + w4
    if sum <= 0.0001 then (0.25, 0.30, 0.25, 0.20)
    else
      def r4(v: Double) = BigDecimal(v / sum).setScale(4, BigDecimal.RoundingMode.HALF_UP).toDouble
      (r4(w1), r4(w2), r4(w3), r4(w4))

  private def round4(v: Double): Double =
    BigDecimal(v).setScale(4, BigDecimal.RoundingMode.HALF_UP).toDouble

  private val ThemeNameEn: Map[String, String] = Map(
    "cloud_glamping" -> "Cloud Glamping",
    "flower_checkin" -> "Seasonal Blooms",
    "hilltop_cafe"   -> "Hilltop Cafe",
    "night_hotpot"   -> "Hotpot & Market"
  )

  private val ThemeSegmentMap: Map[String, (String, String, String)] = Map(
    "cloud_glamping" -> ("teenagers", "Giới trẻ", "Teens"),
    "flower_checkin" -> ("families", "Gia đình", "Families"),
    "hilltop_cafe"   -> ("adults", "Người lớn", "Adults"),
    "night_hotpot"   -> ("families", "Gia đình", "Families")
  )

  private def rainSensitivityNum(raw: String): Double =
    raw.toLowerCase match
      case "high"   => 0.85
      case "medium" => 0.65
      case "low"    => 0.20
      case other    => other.toDoubleOption.getOrElse(0.50)

  private def rainSensitivityLabel(v: ujson.Value): String =
    v match
      case ujson.Str(s) => s
      case ujson.Num(n) =>
        if n >= 0.70 then "high"
        else if n >= 0.40 then "medium"
        else "low"
      case _ => "medium"

  def uiBootstrap(autoEtlIfEmpty: Boolean = true): ujson.Obj =
    val realFactCount = queryJson(
      "SELECT COUNT(*) AS cnt FROM dw.fact_theme_signal WHERE source_coverage_flags <> 'sample_seed'"
    ).arr.head("cnt").num.toLong

    if realFactCount == 0L && autoEtlIfEmpty then
      EtlService.runFullEtl()

    val weeksRows = queryJson(
      """SELECT
        |    d.year_num,
        |    d.week_of_year,
        |    MIN(d.full_date) AS start_date,
        |    MAX(d.full_date) AS end_date,
        |    MIN(d.month_num) AS month_num,
        |    ROUND(AVG(f.temp_avg_c)::numeric, 1) AS temp_c,
        |    ROUND(AVG(f.precip_mm)::numeric, 1) AS precip_mm
        |FROM dw.fact_theme_signal f
        |JOIN dw.dim_date d ON d.date_key = f.date_key
        |GROUP BY d.year_num, d.week_of_year
        |ORDER BY MIN(d.full_date) ASC""".stripMargin
    )

    val monthEnShort = Array("", "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec")
    val weekKeys = ArrayBuffer.empty[(Int, Int)]
    val weeksArr = ujson.Arr.from(weeksRows.arr.map { r =>
      val obj = r.obj
      val y = obj("year_num").num.toInt
      val w = obj("week_of_year").num.toInt
      weekKeys += ((y, w))
      val startStr = obj("start_date").str
      val startDt = LocalDate.parse(startStr)
      val m = startDt.getMonthValue
      ujson.Obj(
        "yearNum" -> y,
        "weekOfYear" -> w,
        "code" -> startDt.format(DateTimeFormatter.ofPattern("MM.dd")),
        "monthVi" -> s"T$m",
        "monthEn" -> monthEnShort(m),
        "tempC" -> obj("temp_c").num,
        "precipMm" -> obj("precip_mm").num,
        "startDate" -> startStr,
        "endDate" -> obj("end_date").str
      )
    })

    val weekIndexMap = weekKeys.zipWithIndex.toMap

    val themeRows = queryJson(
      """SELECT theme_key, theme_code, theme_name, primary_keywords,
        |       is_outdoor, rain_sensitivity, is_active
        |FROM dw.dim_theme
        |ORDER BY theme_key ASC""".stripMargin
    )

    val weeklySignals = queryJson(
      """SELECT
        |    t.theme_code,
        |    d.year_num,
        |    d.week_of_year,
        |    ROUND(AVG(f.seasonal_score)::numeric, 4) AS seasonal_score,
        |    ROUND(AVG(f.momentary_score)::numeric, 4) AS momentary_score,
        |    ROUND(AVG(f.sentiment_score)::numeric, 4) AS sentiment_score,
        |    ROUND(AVG(f.weather_score)::numeric, 4) AS weather_score,
        |    SUM(f.mention_count) AS mentions,
        |    ROUND(AVG(f.positive_review_ratio)::numeric, 4) AS pos_ratio
        |FROM dw.fact_theme_signal f
        |JOIN dw.dim_theme t ON t.theme_key = f.theme_key
        |JOIN dw.dim_date d ON d.date_key = f.date_key
        |GROUP BY t.theme_code, d.year_num, d.week_of_year
        |ORDER BY t.theme_code, MIN(d.full_date) ASC""".stripMargin
    )

    val signalsByTheme = weeklySignals.arr.groupBy(_("theme_code").str)
    val nWeeks = weekKeys.size

    val themesArr = ujson.Arr.from(themeRows.arr.map { r =>
      val obj = r.obj
      val code = obj("theme_code").str
      val nameVi = obj("theme_name").str
      val nameEn = ThemeNameEn.getOrElse(code, nameVi)
      val isOutdoor = obj("is_outdoor").bool
      val (segId, segVi, segEn) = ThemeSegmentMap.getOrElse(
        code,
        if isOutdoor then ("teenagers", "Giới trẻ", "Teens") else ("adults", "Người lớn", "Adults")
      )

      val sArr = Array.fill(nWeeks)(0.5)
      val mArr = Array.fill(nWeeks)(0.5)
      val sentArr = Array.fill(nWeeks)(0.5)
      val wArr = Array.fill(nWeeks)(0.5)
      var totalMentions = 0.0
      var posSum = 0.0
      var posCnt = 0

      signalsByTheme.getOrElse(code, ArrayBuffer.empty).foreach { sig =>
        val yw = (sig("year_num").num.toInt, sig("week_of_year").num.toInt)
        weekIndexMap.get(yw).foreach { idx =>
          sArr(idx) = sig("seasonal_score").num
          mArr(idx) = sig("momentary_score").num
          sentArr(idx) = sig("sentiment_score").num
          wArr(idx) = sig("weather_score").num
          totalMentions += sig("mentions").num
          posSum += sig("pos_ratio").num
          posCnt += 1
        }
      }

      val avgPos = if posCnt > 0 then round4(posSum / posCnt) else 0.45

      ujson.Obj(
        "key" -> code,
        "nameVi" -> nameVi,
        "nameEn" -> nameEn,
        "keywords" -> obj("primary_keywords").str,
        "segmentId" -> segId,
        "segmentVi" -> segVi,
        "segmentEn" -> segEn,
        "isOutdoor" -> isOutdoor,
        "rainSensitivity" -> rainSensitivityNum(obj("rain_sensitivity").str),
        "mentionBase" -> math.round(totalMentions).toDouble,
        "posRatioBase" -> avgPos,
        "active" -> obj("is_active").bool,
        "seasonal" -> ujson.Arr.from(sArr.map(ujson.Num(_))),
        "momentary" -> ujson.Arr.from(mArr.map(ujson.Num(_))),
        "sentiment" -> ujson.Arr.from(sentArr.map(ujson.Num(_))),
        "weather" -> ujson.Arr.from(wArr.map(ujson.Num(_)))
      )
    })

    val eventsRows = queryJson(
      """SELECT event_code, event_name, start_date, end_date, boost, theme_code, is_enabled
        |FROM dw.dss_events
        |ORDER BY start_date ASC""".stripMargin
    )
    val eventsArr = ujson.Arr.from(eventsRows.arr.map { r =>
      val obj = r.obj
      val sd = LocalDate.parse(obj("start_date").str).format(DateTimeFormatter.ofPattern("MM.dd"))
      val ed = LocalDate.parse(obj("end_date").str).format(DateTimeFormatter.ofPattern("MM.dd"))
      ujson.Obj(
        "id" -> obj("event_code").str,
        "nameVi" -> obj("event_name").str,
        "nameEn" -> obj("event_name").str,
        "dateRange" -> s"$sd - $ed",
        "boost" -> obj("boost").num,
        "themeKey" -> obj("theme_code").str,
        "enabled" -> obj("is_enabled").bool
      )
    })

    val balancedWeights: ujson.Value = queryJson(
      "SELECT w1_seasonal, w2_momentary, w3_sentiment, w4_weather FROM dw.dss_model_weights WHERE profile_name = 'balanced'"
    ).arr.headOption.getOrElse(
      ujson.Obj("w1_seasonal" -> 0.25, "w2_momentary" -> 0.30, "w3_sentiment" -> 0.25, "w4_weather" -> 0.20)
    )

    val dalatReviewCnt = queryJson(
      "SELECT COUNT(*) AS cnt FROM raw.kaggle_hotels_users_ratings WHERE location = 'Đà Lạt'"
    ).arr.headOption.map(_("cnt").num.toLong).getOrElse(0L)

    val totalKaggleCnt = queryJson(
      "SELECT COUNT(*) AS cnt FROM raw.kaggle_hotels_users_ratings"
    ).arr.headOption.map(_("cnt").num.toLong).getOrElse(0L)

    DemoLog.branch(
      "LOAD",
      s"UI bootstrap ${DemoLog.dim("← TiDB:")} ${DemoLog.white(s"${weeksArr.arr.size} wks")} ${DemoLog.dim("·")} " +
        s"${DemoLog.white(s"${themesArr.arr.size} themes")} ${DemoLog.dim("·")} " +
        s"${DemoLog.white(s"${eventsArr.arr.size} events")} ${DemoLog.dim("·")} " +
        s"${DemoLog.green(DemoLog.fmtInt(dalatReviewCnt))} Da Lat / ${DemoLog.white(DemoLog.fmtInt(totalKaggleCnt))} raw"
    )
    DemoLog.subLeaf(s"Fact coverage: ${DemoLog.white(DemoLog.fmtInt(realFactCount))} rows ${DemoLog.dim("(source=kaggle+open_meteo)")}")

    ujson.Obj(
      "weeks" -> weeksArr,
      "themes" -> themesArr,
      "events" -> eventsArr,
      "weights" -> balancedWeights,
      "meta" -> ujson.Obj(
        "source" -> "TiDB Cloud (Kaggle + Open-Meteo)",
        "dalat_reviews" -> dalatReviewCnt.toDouble,
        "total_kaggle_rows" -> totalKaggleCnt.toDouble,
        "fact_rows" -> realFactCount.toDouble
      )
    )

  def health(): ujson.Obj =
    val cfg = AppConfig.load
    val t0 = System.nanoTime()
    val rows = queryJson("SELECT version() AS ver, current_database() AS db")
    val rttMs = (System.nanoTime() - t0) / 1_000_000L
    val first = rows.arr.headOption.map(_.obj)
    val dbName = first.flatMap(_.get("db")).map(_.str).getOrElse("?")
    DemoLog.branch("DB PING", s"${DemoLog.green("CONNECTED")} ${DemoLog.dim("·")} ${DemoLog.white(DemoLog.fmtMs(rttMs))} ${DemoLog.dim("·")} ${DemoLog.dim(DemoLog.maskHost(cfg.dbHost))}/$dbName")
    ujson.Obj(
      "status" -> "ok",
      "database_connected" -> true,
      "database_version" -> first.flatMap(_.get("ver")).getOrElse(ujson.Null),
      "database_name" -> first.flatMap(_.get("db")).getOrElse(ujson.Null),
      "host" -> cfg.dbHost
    )

  def snapshot(): ujson.Obj =
    val themes = queryJson(
      """SELECT theme_key, theme_code, theme_name, theme_category, primary_keywords,
        |       is_outdoor, ideal_temp_min_c, ideal_temp_max_c, rain_sensitivity, is_active
        |FROM dw.dim_theme
        |ORDER BY theme_key""".stripMargin
    )
    val segments = queryJson(
      """SELECT segment_key, segment_code, segment_name, age_bracket,
        |       travel_party_type, preferred_channels, booking_lead_days
        |FROM dw.dim_segment
        |ORDER BY segment_key""".stripMargin
    )
    val weights = queryJson(
      """SELECT profile_name, w1_seasonal, w2_momentary, w3_sentiment, w4_weather, updated_at
        |FROM dw.dss_model_weights
        |ORDER BY profile_name""".stripMargin
    )
    val events = queryJson(
      """SELECT event_code, event_name, start_date, end_date, boost, theme_code, is_enabled
        |FROM dw.dss_events
        |ORDER BY start_date""".stripMargin
    )
    val factStatsArr = queryJson(
      """SELECT COUNT(*) AS fact_rows,
        |       MIN(d.full_date) AS min_date,
        |       MAX(d.full_date) AS max_date
        |FROM dw.fact_theme_signal f
        |JOIN dw.dim_date d ON d.date_key = f.date_key""".stripMargin
    )
    val factStats = factStatsArr.arr.headOption.getOrElse(
      ujson.Obj("fact_rows" -> 0, "min_date" -> ujson.Null, "max_date" -> ujson.Null)
    )
    ujson.Obj(
      "themes" -> themes,
      "segments" -> segments,
      "weights" -> weights,
      "events" -> events,
      "fact_stats" -> factStats
    )

  def runWhatIf(body: ujson.Value): ujson.Obj =
    val obj = body.obj
    val (w1, w2, w3, w4) = normalizeWeights(
      obj.get("w1_seasonal").map(_.num).getOrElse(0.25),
      obj.get("w2_momentary").map(_.num).getOrElse(0.30),
      obj.get("w3_sentiment").map(_.num).getOrElse(0.25),
      obj.get("w4_weather").map(_.num).getOrElse(0.20)
    )
    val startDate = obj.get("start_date").filter(!_.isNull).map(v => LocalDate.parse(v.str))
    val endDate = obj.get("end_date").filter(!_.isNull).map(v => LocalDate.parse(v.str))
    val segmentCode = obj.get("segment_code").filter(!_.isNull).map(_.str).getOrElse("all")
    val simRain = obj.get("sim_force_rain").exists(_.bool)
    val simCold = obj.get("sim_cold_snap").exists(_.bool)
    val simHoliday = obj.get("sim_holiday_peak").exists(_.bool)
    val simMomentary = obj.get("sim_momentary_boost").exists(_.bool)

    val conditions = ArrayBuffer("t.is_active = TRUE")
    val binders = ArrayBuffer.empty[(PreparedStatement, Int) => Unit]

    startDate.foreach { d =>
      conditions += "d.full_date >= ?"
      binders += ((ps, idx) => ps.setDate(idx, SqlDate.valueOf(d)))
    }
    endDate.foreach { d =>
      conditions += "d.full_date <= ?"
      binders += ((ps, idx) => ps.setDate(idx, SqlDate.valueOf(d)))
    }
    if segmentCode != "all" && segmentCode.nonEmpty then
      conditions += "s.segment_code = ?"
      binders += ((ps, idx) => ps.setString(idx, segmentCode))

    val sql =
      s"""SELECT
         |    t.theme_code,
         |    t.theme_name,
         |    t.theme_category,
         |    t.primary_keywords,
         |    t.is_outdoor,
         |    t.rain_sensitivity,
         |    s.segment_code,
         |    s.segment_name,
         |    COUNT(*) AS day_count,
         |    ROUND(AVG(f.seasonal_score)::numeric, 4) AS seasonal_score,
         |    ROUND(AVG(f.momentary_score)::numeric, 4) AS momentary_score,
         |    ROUND(AVG(f.sentiment_score)::numeric, 4) AS sentiment_score,
         |    ROUND(AVG(f.weather_score)::numeric, 4) AS weather_score,
         |    ROUND(AVG(
         |        ? * f.seasonal_score +
         |        ? * f.momentary_score +
         |        ? * f.sentiment_score +
         |        ? * f.weather_score
         |    )::numeric, 4) AS base_simulated_score,
         |    SUM(f.mention_count) AS total_mentions,
         |    ROUND(AVG(f.positive_review_ratio)::numeric, 4) AS avg_positive_ratio,
         |    ROUND(AVG(f.trends_recent_7d)::numeric, 2) AS avg_trends_recent_7d,
         |    ROUND(AVG(f.trends_seasonal_avg)::numeric, 2) AS avg_trends_seasonal,
         |    ROUND(AVG(f.temp_avg_c)::numeric, 1) AS avg_temp_c,
         |    ROUND(AVG(f.precip_mm)::numeric, 1) AS avg_precip_mm
         |FROM dw.fact_theme_signal f
         |JOIN dw.dim_date d ON d.date_key = f.date_key
         |JOIN dw.dim_theme t ON t.theme_key = f.theme_key
         |JOIN dw.dim_segment s ON s.segment_key = f.segment_key
         |WHERE ${conditions.mkString(" AND ")}
         |GROUP BY
         |    t.theme_code, t.theme_name, t.theme_category, t.primary_keywords,
         |    t.is_outdoor, t.rain_sensitivity, s.segment_code, s.segment_name
         |ORDER BY base_simulated_score DESC""".stripMargin

    val rawRows = queryJson(
      sql,
      ps =>
        ps.setDouble(1, w1)
        ps.setDouble(2, w2)
        ps.setDouble(3, w3)
        ps.setDouble(4, w4)
        for (binder, i) <- binders.zipWithIndex do binder(ps, 5 + i)
    )

    val adjusted = rawRows.arr.map { rowVal =>
      val row = rowVal.obj
      var seasonal = row("seasonal_score").num
      var momentary = row("momentary_score").num
      val sentiment = row("sentiment_score").num
      var weather = row("weather_score").num
      val isOutdoor = row("is_outdoor").bool

      if simRain then
        val penalty = if isOutdoor then 0.45 else 0.05
        weather = math.max(0.0, round4(weather - penalty))
      if simCold then
        val delta = if !isOutdoor then 0.08 else -0.05
        weather = math.min(1.0, math.max(0.0, round4(weather + delta)))
      if simHoliday then
        seasonal = math.min(1.0, round4(seasonal + 0.12))
      if simMomentary then
        momentary = math.min(1.0, round4(momentary + 0.15))

      val simulatedScore = round4(w1 * seasonal + w2 * momentary + w3 * sentiment + w4 * weather)
      val out = ujson.Obj.from(row.toSeq)
      out("seasonal_score") = seasonal
      out("momentary_score") = momentary
      out("sentiment_score") = sentiment
      out("weather_score") = weather
      out("simulated_score") = simulatedScore
      out
    }.sortBy(r => -r("simulated_score").num)

    val backup = adjusted.find(r => !r("is_outdoor").bool).orElse(adjusted.lastOption)
    val activeFlags = Seq(
      if simRain then Some("RAIN") else None,
      if simCold then Some("COLD") else None,
      if simHoliday then Some("HOLIDAY") else None,
      if simMomentary then Some("VIRAL") else None
    ).flatten
    val flagText =
      if activeFlags.isEmpty then DemoLog.dim("BASELINE")
      else activeFlags.map(DemoLog.yellow).mkString(DemoLog.dim(" + "))
    DemoLog.branch(
      "WHAT-IF",
      f"seg=${DemoLog.white(segmentCode)} ${DemoLog.dim("·")} flags=[$flagText] ${DemoLog.dim("·")} w=(${w1}%.2f,${w2}%.2f,${w3}%.2f,${w4}%.2f)"
    )
    adjusted.take(3).zipWithIndex.foreach { case (r, idx) =>
      val score = r("simulated_score").num
      val base = r("base_simulated_score").num
      val delta = score - base
      val tag = if r("is_outdoor").bool then DemoLog.dim("outdoor") else DemoLog.green("indoor ")
      val line = f"#${idx + 1} ${DemoLog.slate(f"${r("theme_code").str}%-16s")} score=${DemoLog.white(f"$score%.4f")} (${DemoLog.deltaStr(delta)}) $tag"
      DemoLog.subBranch(line)
    }
    backup.foreach { b =>
      DemoLog.subLeaf(s"Backup (indoor): ${DemoLog.green(b("theme_code").str)} ${DemoLog.dim(f"score=${b("simulated_score").num}%.4f")}")
    }

    ujson.Obj(
      "weights" -> ujson.Obj("w1" -> w1, "w2" -> w2, "w3" -> w3, "w4" -> w4),
      "top_themes" -> ujson.Arr.from(adjusted.take(3)),
      "ranked_themes" -> ujson.Arr.from(adjusted),
      "backup_theme" -> backup.getOrElse(ujson.Null)
    )

  def themeSeries(themeCode: String, startDate: Option[LocalDate], endDate: Option[LocalDate]): ujson.Arr =
    val conditions = ArrayBuffer("t.theme_code = ?")
    val binders = ArrayBuffer.empty[(PreparedStatement, Int) => Unit]
    binders += ((ps, idx) => ps.setString(idx, themeCode))

    startDate.foreach { d =>
      conditions += "d.full_date >= ?"
      binders += ((ps, idx) => ps.setDate(idx, SqlDate.valueOf(d)))
    }
    endDate.foreach { d =>
      conditions += "d.full_date <= ?"
      binders += ((ps, idx) => ps.setDate(idx, SqlDate.valueOf(d)))
    }

    val sql =
      s"""SELECT
         |    d.full_date,
         |    s.segment_code,
         |    w.weather_code,
         |    w.condition_label,
         |    f.seasonal_score,
         |    f.momentary_score,
         |    f.sentiment_score,
         |    f.weather_score,
         |    f.default_opportunity_score,
         |    f.trends_recent_7d,
         |    f.trends_seasonal_avg,
         |    f.mention_count,
         |    f.positive_review_ratio,
         |    f.temp_avg_c,
         |    f.precip_mm
         |FROM dw.fact_theme_signal f
         |JOIN dw.dim_date d ON d.date_key = f.date_key
         |JOIN dw.dim_theme t ON t.theme_key = f.theme_key
         |JOIN dw.dim_segment s ON s.segment_key = f.segment_key
         |JOIN dw.dim_weather w ON w.weather_key = f.weather_key
         |WHERE ${conditions.mkString(" AND ")}
         |ORDER BY d.full_date ASC""".stripMargin

    queryJson(sql, ps => for (b, i) <- binders.zipWithIndex do b(ps, 1 + i))

  def createTheme(body: ujson.Value): ujson.Obj =
    val obj = body.obj
    val rows = queryJson(
      """INSERT INTO dw.dim_theme (
        |    theme_code, theme_name, theme_category, primary_keywords,
        |    is_outdoor, ideal_temp_min_c, ideal_temp_max_c, rain_sensitivity, is_active
        |) VALUES (?, ?, ?, ?, ?, ?, ?, ?, TRUE)
        |RETURNING *""".stripMargin,
      ps =>
        ps.setString(1, obj("theme_code").str)
        ps.setString(2, obj("theme_name").str)
        ps.setString(3, obj.get("theme_category").map(_.str).getOrElse("Custom"))
        ps.setString(4, obj("primary_keywords").str)
        ps.setBoolean(5, obj.get("is_outdoor").map(_.bool).getOrElse(true))
        ps.setDouble(6, obj.get("ideal_temp_min_c").map(_.num).getOrElse(12.0))
        ps.setDouble(7, obj.get("ideal_temp_max_c").map(_.num).getOrElse(22.0))
        ps.setString(8, obj.get("rain_sensitivity").map(rainSensitivityLabel).getOrElse("medium"))
    )
    val created = rows.arr.head.obj
    val code = created("theme_code").str
    val kw = created("primary_keywords").str
    val envLabel = if created("is_outdoor").bool then "outdoor" else "indoor"
    DemoLog.branch("THEME", s"Inserted ${DemoLog.white(code)} ($envLabel, kw='$kw') ${DemoLog.dim("→ dw.dim_theme")}")
    DemoLog.subBranch("Re-running ETL to score new theme across Kaggle Da Lat reviews...")
    EtlService.runFullEtl()
    created

  def toggleTheme(themeCode: String): Option[ujson.Obj] =
    val rows = queryJson(
      """UPDATE dw.dim_theme
        |SET is_active = NOT is_active
        |WHERE theme_code = ?
        |RETURNING theme_code, theme_name, is_active""".stripMargin,
      ps => ps.setString(1, themeCode)
    )
    val updated: Option[ujson.Obj] = rows.arr.headOption.map(_.obj)
    updated.foreach { u =>
      val state = if u("is_active").bool then DemoLog.green("ACTIVE") else DemoLog.yellow("PAUSED")
      DemoLog.branch("THEME", s"Toggled ${DemoLog.white(themeCode)} ${DemoLog.dim("→")} $state ${DemoLog.dim("(dw.dim_theme)")}")
    }
    updated

  def createEvent(body: ujson.Value): ujson.Obj =
    val obj = body.obj
    val rows = queryJson(
      """INSERT INTO dw.dss_events (event_code, event_name, start_date, end_date, boost, theme_code, is_enabled)
        |VALUES (?, ?, ?, ?, ?, ?, TRUE)
        |ON CONFLICT (event_code) DO UPDATE SET
        |    event_name = EXCLUDED.event_name,
        |    start_date = EXCLUDED.start_date,
        |    end_date = EXCLUDED.end_date,
        |    boost = EXCLUDED.boost,
        |    theme_code = EXCLUDED.theme_code
        |RETURNING *""".stripMargin,
      ps =>
        ps.setString(1, obj("event_code").str)
        ps.setString(2, obj("event_name").str)
        ps.setDate(3, SqlDate.valueOf(LocalDate.parse(obj("start_date").str)))
        ps.setDate(4, SqlDate.valueOf(LocalDate.parse(obj("end_date").str)))
        ps.setDouble(5, obj.get("boost").map(_.num).getOrElse(0.15))
        ps.setString(6, obj("theme_code").str)
    )
    val saved = rows.arr.head.obj
    DemoLog.branch("EVENT", s"Upserted ${DemoLog.white(saved("event_code").str)} (boost=+${saved("boost").num}, theme=${saved("theme_code").str}) ${DemoLog.dim("→ dw.dss_events")}")
    saved

  def toggleEvent(eventCode: String): Option[ujson.Obj] =
    val rows = queryJson(
      """UPDATE dw.dss_events
        |SET is_enabled = NOT is_enabled
        |WHERE event_code = ?
        |RETURNING event_code, event_name, is_enabled""".stripMargin,
      ps => ps.setString(1, eventCode)
    )
    val updated: Option[ujson.Obj] = rows.arr.headOption.map(_.obj)
    updated.foreach { u =>
      val state = if u("is_enabled").bool then DemoLog.green("ENABLED") else DemoLog.yellow("DISABLED")
      DemoLog.branch("EVENT", s"Toggled ${DemoLog.white(eventCode)} ${DemoLog.dim("→")} $state ${DemoLog.dim("(dw.dss_events)")}")
    }
    updated

  def updateWeights(body: ujson.Value): ujson.Obj =
    val obj = body.obj
    val profile = obj.get("profile_name").map(_.str).getOrElse("balanced")
    val (w1, w2, w3, w4) = normalizeWeights(
      obj("w1_seasonal").num,
      obj("w2_momentary").num,
      obj("w3_sentiment").num,
      obj("w4_weather").num
    )
    val rows = queryJson(
      """INSERT INTO dw.dss_model_weights (profile_name, w1_seasonal, w2_momentary, w3_sentiment, w4_weather)
        |VALUES (?, ?, ?, ?, ?)
        |ON CONFLICT (profile_name) DO UPDATE SET
        |    w1_seasonal = EXCLUDED.w1_seasonal,
        |    w2_momentary = EXCLUDED.w2_momentary,
        |    w3_sentiment = EXCLUDED.w3_sentiment,
        |    w4_weather = EXCLUDED.w4_weather,
        |    updated_at = CURRENT_TIMESTAMP
        |RETURNING *""".stripMargin,
      ps =>
        ps.setString(1, profile)
        ps.setDouble(2, w1)
        ps.setDouble(3, w2)
        ps.setDouble(4, w3)
        ps.setDouble(5, w4)
    )
    DemoLog.branch("WEIGHTS", s"Updated profile ${DemoLog.white(profile)} ${DemoLog.dim("→ dw.dss_model_weights")}")
    DemoLog.subLeaf(f"S=${w1}%.2f · M=${w2}%.2f · Sent=${w3}%.2f · W=${w4}%.2f")
    rows.arr.head.obj

  def recordFeedback(body: ujson.Value): ujson.Obj =
    val obj = body.obj
    val chosen = obj("chosen_themes").arr.map(_.str).mkString(", ")
    val notes = obj.get("notes").filter(!_.isNull).map(_.str).getOrElse("")
    val autoBoost = obj.get("auto_boost_momentary").forall(_.bool)

    var (w1, w2, w3, w4) = normalizeWeights(
      obj("w1_seasonal").num,
      obj("w2_momentary").num,
      obj("w3_sentiment").num,
      obj("w4_weather").num
    )
    if autoBoost then
      w2 = math.min(0.45, w2 + 0.02)
      val norm = normalizeWeights(w1, w2, w3, w4)
      w1 = norm._1; w2 = norm._2; w3 = norm._3; w4 = norm._4

    Database.withTransaction { conn =>
      val logRow = Using.resource(
        conn.prepareStatement(
          """INSERT INTO dw.dss_feedback_log (
            |    chosen_themes, w1_seasonal, w2_momentary, w3_sentiment, w4_weather, notes
            |) VALUES (?, ?, ?, ?, ?, ?)
            |RETURNING *""".stripMargin
        )
      ) { ps =>
        ps.setString(1, chosen)
        ps.setDouble(2, w1)
        ps.setDouble(3, w2)
        ps.setDouble(4, w3)
        ps.setDouble(5, w4)
        ps.setString(6, if notes.nonEmpty then notes else null)
        Using.resource(ps.executeQuery())(rsToJsonArray).arr.head
      }

      Using.resource(
        conn.prepareStatement(
          """UPDATE dw.dss_model_weights
            |SET w1_seasonal = ?, w2_momentary = ?, w3_sentiment = ?, w4_weather = ?,
            |    updated_at = CURRENT_TIMESTAMP
            |WHERE profile_name = 'balanced'""".stripMargin
        )
      ) { ps =>
        ps.setDouble(1, w1)
        ps.setDouble(2, w2)
        ps.setDouble(3, w3)
        ps.setDouble(4, w4)
        ps.executeUpdate()
      }

      DemoLog.branch("FEEDBACK", s"Saved [${DemoLog.white(chosen)}] ${DemoLog.dim("→ dw.dss_feedback_log")}")
      val boostNote = if autoBoost then s" ${DemoLog.green("(auto-boost w2 +0.02)")}" else ""
      DemoLog.subLeaf(f"Updated balanced: S=$w1%.4f · M=$w2%.4f · Sent=$w3%.4f · W=$w4%.4f$boostNote")
      ujson.Obj(
        "feedback" -> logRow,
        "updated_balanced_weights" -> ujson.Obj("w1" -> w1, "w2" -> w2, "w3" -> w3, "w4" -> w4)
      )
    }

  def listIngestAudit(limit: Int): ujson.Arr =
    queryJson(
      """SELECT batch_id, dataset_slug, file_name, target_table, row_count, status, message, ingested_at
        |FROM raw.ingest_audit
        |ORDER BY batch_id DESC
        |LIMIT ?""".stripMargin,
      ps => ps.setInt(1, limit)
    )

  def seedSampleFacts(): Int =
    val baseThemes = Seq(
      ("cloud_glamping", "teenagers", 0.78, 0.85, 0.86, 0.90, 1420, 0.86),
      ("flower_checkin", "families", 0.80, 0.72, 0.82, 0.85, 1850, 0.84),
      ("hilltop_cafe", "adults", 0.74, 0.70, 0.85, 0.86, 1180, 0.89),
      ("night_hotpot", "families", 0.79, 0.76, 0.80, 0.91, 1620, 0.81)
    )
    val start = LocalDate.of(2026, 11, 1)
    val sampleDates = (0 until 8).map(i => start.plusDays(i * 7L))
    WeatherSyncService.upsertDimDates(sampleDates)

    def loadKeyMap(sql: String): Map[String, Int] =
      Database.withConnection { conn =>
        Using.resource(conn.createStatement()) { st =>
          Using.resource(st.executeQuery(sql)) { rs =>
            val m = scala.collection.mutable.Map.empty[String, Int]
            while rs.next() do m(rs.getString(1)) = rs.getInt(2)
            m.toMap
          }
        }
      }

    val themeMap = loadKeyMap("SELECT theme_code, theme_key FROM dw.dim_theme")
    val segMap = loadKeyMap("SELECT segment_code, segment_key FROM dw.dim_segment")
    val weatherMap = loadKeyMap("SELECT weather_code, weather_key FROM dw.dim_weather")

    val insertSql =
      """INSERT INTO dw.fact_theme_signal (
        |    date_key, theme_key, segment_key, weather_key,
        |    seasonal_score, momentary_score, sentiment_score, weather_score,
        |    default_opportunity_score,
        |    trends_recent_7d, trends_seasonal_avg, mention_count,
        |    positive_review_ratio, temp_avg_c, precip_mm, source_coverage_flags
        |) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        |ON CONFLICT (date_key, theme_key, segment_key, weather_key) DO UPDATE SET
        |    seasonal_score = EXCLUDED.seasonal_score,
        |    momentary_score = EXCLUDED.momentary_score,
        |    sentiment_score = EXCLUDED.sentiment_score,
        |    weather_score = EXCLUDED.weather_score,
        |    default_opportunity_score = EXCLUDED.default_opportunity_score,
        |    source_coverage_flags = EXCLUDED.source_coverage_flags,
        |    etl_batch_ts = CURRENT_TIMESTAMP""".stripMargin

    var upserted = 0
    Database.withTransaction { conn =>
      Using.resource(conn.prepareStatement(insertSql)) { ps =>
        for (d, idx) <- sampleDates.zipWithIndex do
          val dateKey = d.format(DateTimeFormatter.BASIC_ISO_DATE).toInt
          val tempC = BigDecimal(17.5 - idx * 0.4).setScale(1, BigDecimal.RoundingMode.HALF_UP).toDouble
          val precip = BigDecimal(math.max(0.2, 3.0 - idx * 0.35)).setScale(1, BigDecimal.RoundingMode.HALF_UP).toDouble
          val wCode = WeatherSyncService.classifyWeatherCode(tempC, precip)
          val weatherKey = weatherMap(wCode)

          for (tCode, segCode, sBase, mBase, sentBase, wBase, mentions, posRatio) <- baseThemes do
            if themeMap.contains(tCode) && segMap.contains(segCode) then
              val delta = (idx - 3) * 0.02
              val s = round4(math.min(1.0, math.max(0.0, sBase + delta)))
              val m = round4(math.min(1.0, math.max(0.0, mBase + delta * 1.2)))
              val sent = round4(math.min(1.0, math.max(0.0, sentBase + delta * 0.5)))
              val w = round4(math.min(1.0, math.max(0.0, wBase)))
              val defScore = round4(0.25 * s + 0.30 * m + 0.25 * sent + 0.20 * w)

              ps.setInt(1, dateKey)
              ps.setInt(2, themeMap(tCode))
              ps.setInt(3, segMap(segCode))
              ps.setInt(4, weatherKey)
              ps.setDouble(5, s)
              ps.setDouble(6, m)
              ps.setDouble(7, sent)
              ps.setDouble(8, w)
              ps.setDouble(9, defScore)
              ps.setDouble(10, BigDecimal(60.0 + m * 35.0).setScale(2, BigDecimal.RoundingMode.HALF_UP).toDouble)
              ps.setDouble(11, BigDecimal(55.0 + s * 30.0).setScale(2, BigDecimal.RoundingMode.HALF_UP).toDouble)
              ps.setInt(12, mentions / 7)
              ps.setDouble(13, posRatio)
              ps.setDouble(14, tempC)
              ps.setDouble(15, precip)
              ps.setString(16, "sample_seed")
              ps.addBatch()
              upserted += 1
        ps.executeBatch()
      }
    }
    upserted
