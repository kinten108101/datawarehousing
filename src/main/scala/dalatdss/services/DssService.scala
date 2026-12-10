package dalatdss.services

import dalatdss.config.AppConfig
import dalatdss.db.Database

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

  def health(): ujson.Obj =
    val cfg = AppConfig.load
    val rows = queryJson("SELECT version() AS ver, current_database() AS db")
    val first = rows.arr.headOption.map(_.obj)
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
        ps.setString(8, obj.get("rain_sensitivity").map(_.str).getOrElse("medium"))
    )
    rows.arr.head.obj

  def toggleTheme(themeCode: String): Option[ujson.Obj] =
    val rows = queryJson(
      """UPDATE dw.dim_theme
        |SET is_active = NOT is_active
        |WHERE theme_code = ?
        |RETURNING theme_code, theme_name, is_active""".stripMargin,
      ps => ps.setString(1, themeCode)
    )
    rows.arr.headOption.map(_.obj)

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
    rows.arr.head.obj

  def toggleEvent(eventCode: String): Option[ujson.Obj] =
    val rows = queryJson(
      """UPDATE dw.dss_events
        |SET is_enabled = NOT is_enabled
        |WHERE event_code = ?
        |RETURNING event_code, event_name, is_enabled""".stripMargin,
      ps => ps.setString(1, eventCode)
    )
    rows.arr.headOption.map(_.obj)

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
