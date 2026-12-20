package dalatdss.services

import dalatdss.db.Database
import dalatdss.util.DemoLog

import java.sql.Date as SqlDate
import java.time.LocalDate
import java.time.format.DateTimeFormatter
import scala.collection.mutable.ArrayBuffer
import scala.util.Using
import scala.util.matching.Regex

object EtlService:

  private final case class KaggleReview(hotelId: String, nameHotel: String, descriptions: String, rating: Double)
  private final case class ThemeMeta(
    themeKey: Int,
    themeCode: String,
    primaryKeywords: String,
    isOutdoor: Boolean,
    idealTempMin: Double,
    idealTempMax: Double,
    rainSensitivity: String,
    segmentCode: String
  )
  private final case class DailyWeather(obsDate: LocalDate, tempAvgC: Double, precipMm: Double, weatherCode: String)

  private val BuiltinThemeSynonyms: Map[String, String] = Map(
    "cloud_glamping" -> "mây|glamping|cắm trại|lều|săn mây|thông|đồi|rừng|núi",
    "flower_checkin" -> "hoa|dã quỳ|cỏ|check-in|vườn|hồ xuân hương|công viên|quảng trường",
    "hilltop_cafe"   -> "cafe|cà phê|bánh|hoàng hôn|view|sân hiên|ban công|trà|sân thượng|tầm nhìn",
    "night_hotpot"   -> "lẩu|chợ đêm|ẩm thực|nướng|bbq|nhà hàng|bữa|ăn uống|đồ ăn"
  )

  private val BuiltinSegmentMapping: Map[String, String] = Map(
    "cloud_glamping" -> "teenagers",
    "flower_checkin" -> "families",
    "hilltop_cafe"   -> "adults",
    "night_hotpot"   -> "families"
  )

  private def clamp01(v: Double): Double = math.max(0.0, math.min(1.0, v))
  private def round4(v: Double): Double = BigDecimal(clamp01(v)).setScale(4, BigDecimal.RoundingMode.HALF_UP).toDouble
  private def round2(v: Double): Double = BigDecimal(v).setScale(2, BigDecimal.RoundingMode.HALF_UP).toDouble

  private def buildKeywordRegex(themeCode: String, primaryKeywords: String): Regex =
    val customTokens = primaryKeywords
      .split("[,;|]")
      .map(_.trim)
      .filter(_.nonEmpty)
      .map(Regex.quote)
    val basePattern = BuiltinThemeSynonyms.getOrElse(themeCode, "")
    val combined = (customTokens.toSeq :+ basePattern).filter(_.nonEmpty).mkString("|")
    val safePattern = if combined.nonEmpty then combined else Regex.quote(themeCode)
    s"(?iu)($safePattern)".r

  private def computeWeatherScore(th: ThemeMeta, tempC: Double, precipMm: Double): Double =
    val idealMid = (th.idealTempMin + th.idealTempMax) / 2.0
    val halfSpan = math.max(2.0, (th.idealTempMax - th.idealTempMin) / 2.0)
    val tempPenalty = math.max(0.0, math.abs(tempC - idealMid) - halfSpan) * 0.06

    val rainWeight = th.rainSensitivity.toLowerCase match
      case "high"   => 0.085
      case "medium" => 0.045
      case _        => 0.012
    val rainPenalty = if th.isOutdoor then precipMm * rainWeight else precipMm * 0.005
    val indoorColdBonus = if !th.isOutdoor && tempC < 16.5 then 0.08 else 0.0

    clamp01(0.92 - tempPenalty - rainPenalty + indoorColdBonus)

  private def computeSeasonalScore(th: ThemeMeta, d: LocalDate, mentionShare: Double): Double =
    val doy = d.getDayOfYear
    // Da Lat winter/Christmas & flower-season curve peaking around mid-Dec to Jan
    val winterFactor = 0.5 + 0.5 * math.cos(2.0 * math.Pi * (doy - 355) / 365.0)
    val base = th.themeCode match
      case "cloud_glamping" => 0.58 + 0.28 * winterFactor
      case "flower_checkin" => 0.62 + 0.24 * math.sin(2.0 * math.Pi * (doy - 270) / 180.0).abs
      case "hilltop_cafe"   => 0.66 + 0.14 * winterFactor
      case "night_hotpot"   => 0.60 + 0.26 * winterFactor
      case _                => 0.55 + 0.20 * winterFactor
    clamp01(base + math.min(0.10, mentionShare * 0.12))

  private def hasKaggleRawRows(): Boolean =
    Database.withConnection { conn =>
      Using.resource(conn.createStatement()) { st =>
        val exists = Using.resource(
          st.executeQuery(
            "SELECT 1 FROM information_schema.tables WHERE table_schema = 'raw' AND table_name = 'kaggle_hotels_users_ratings'"
          )
        )(_.next())
        if !exists then false
        else
          Using.resource(st.executeQuery("SELECT COUNT(*) FROM raw.kaggle_hotels_users_ratings")) { rs =>
            rs.next() && rs.getLong(1) > 0L
          }
      }
    }

  private def loadDaLatReviews(): Seq[KaggleReview] =
    Database.withConnection { conn =>
      Using.resource(
        conn.prepareStatement(
          """SELECT COALESCE(hotelid, '') AS hotelid,
            |       COALESCE(name_hotel, '') AS name_hotel,
            |       COALESCE(descriptions, '') AS descriptions,
            |       NULLIF(TRIM(rating), '') AS rating
            |FROM raw.kaggle_hotels_users_ratings
            |WHERE location = 'Đà Lạt'""".stripMargin
        )
      ) { ps =>
        Using.resource(ps.executeQuery()) { rs =>
          val buf = ArrayBuffer.empty[KaggleReview]
          while rs.next() do
            val r = Option(rs.getString("rating")).flatMap(_.toDoubleOption).getOrElse(7.0)
            buf += KaggleReview(
              rs.getString("hotelid"),
              rs.getString("name_hotel"),
              rs.getString("descriptions"),
              r
            )
          buf.toSeq
        }
      }
    }

  private def loadThemes(): Seq[ThemeMeta] =
    Database.withConnection { conn =>
      Using.resource(
        conn.prepareStatement(
          """SELECT theme_key, theme_code, primary_keywords, is_outdoor,
            |       ideal_temp_min_c, ideal_temp_max_c, rain_sensitivity
            |FROM dw.dim_theme
            |ORDER BY theme_key""".stripMargin
        )
      ) { ps =>
        Using.resource(ps.executeQuery()) { rs =>
          val buf = ArrayBuffer.empty[ThemeMeta]
          while rs.next() do
            val code = rs.getString("theme_code")
            val seg = BuiltinSegmentMapping.getOrElse(code, if rs.getBoolean("is_outdoor") then "teenagers" else "adults")
            buf += ThemeMeta(
              themeKey = rs.getInt("theme_key"),
              themeCode = code,
              primaryKeywords = rs.getString("primary_keywords"),
              isOutdoor = rs.getBoolean("is_outdoor"),
              idealTempMin = rs.getDouble("ideal_temp_min_c"),
              idealTempMax = rs.getDouble("ideal_temp_max_c"),
              rainSensitivity = rs.getString("rain_sensitivity"),
              segmentCode = seg
            )
          buf.toSeq
        }
      }
    }

  private def loadWeatherHistory(startDate: LocalDate, endDate: LocalDate): Seq[DailyWeather] =
    Database.withConnection { conn =>
      Using.resource(
        conn.prepareStatement(
          """SELECT obs_date, temp_avg_c, precip_mm, weather_code
            |FROM raw.open_meteo_daily
            |WHERE obs_date BETWEEN ? AND ?
            |ORDER BY obs_date ASC""".stripMargin
        )
      ) { ps =>
        ps.setDate(1, SqlDate.valueOf(startDate))
        ps.setDate(2, SqlDate.valueOf(endDate))
        Using.resource(ps.executeQuery()) { rs =>
          val buf = ArrayBuffer.empty[DailyWeather]
          while rs.next() do
            buf += DailyWeather(
              rs.getDate("obs_date").toLocalDate,
              rs.getDouble("temp_avg_c"),
              rs.getDouble("precip_mm"),
              rs.getString("weather_code")
            )
          buf.toSeq
        }
      }
    }

  private def loadKeyMap(sql: String): Map[String, Int] =
    Database.withConnection { conn =>
      Using.resource(conn.createStatement()) { st =>
        Using.resource(st.executeQuery(sql)) { rs =>
          val m = scala.collection.mutable.Map.empty[String, Int]
          while rs.next() do m(rs.getString(1)) = rs.getInt(2)
          m.toMap
        }
      }
    }

  def runFullEtl(
    startDate: LocalDate = LocalDate.of(2026, 10, 1),
    endDate: LocalDate = LocalDate.now()
  ): ujson.Obj =
    val etlStart = System.nanoTime()
    DemoLog.branch("ETL 1/5", s"Ensuring ${DemoLog.dim("raw/dw")} schemas & reference dimensions")
    Database.initDatabase(seed = true)

    if !hasKaggleRawRows() then
      DemoLog.branch("ETL 2/5", s"${DemoLog.dim("raw.kaggle_hotels_users_ratings")} empty ${DemoLog.dim("→")} triggering Kaggle download")
      KaggleIngestService.ingestDataset(None, forceRefresh = false, truncateBeforeLoad = true)
    else DemoLog.branch("ETL 2/5", s"Verified cached rows in ${DemoLog.dim("raw.kaggle_hotels_users_ratings")}")

    DemoLog.branch("ETL 3/5", s"Syncing Open-Meteo window ${DemoLog.white(s"$startDate → $endDate")}")
    WeatherSyncService.syncOpenMeteo(startDate, endDate)

    DemoLog.branch("ETL 4/5", s"Filtering Da Lat reviews & scoring ${DemoLog.dim("dw.dim_theme")} keywords")
    val reviews = loadDaLatReviews()
    if reviews.isEmpty then
      throw new IllegalStateException("No Da Lat rows found in raw.kaggle_hotels_users_ratings.")

    val themes = loadThemes()
    val weatherDays = loadWeatherHistory(startDate, endDate)
    if weatherDays.isEmpty then
      throw new IllegalStateException("No daily weather rows available in raw.open_meteo_daily.")

    DemoLog.subBranch(
      s"Funnel: ${DemoLog.white(DemoLog.fmtInt(reviews.size))} Da Lat reviews ${DemoLog.dim("×")} " +
        s"${DemoLog.white(themes.size.toString)} themes ${DemoLog.dim("×")} " +
        s"${DemoLog.white(weatherDays.size.toString)} days"
    )

    val segMap = loadKeyMap("SELECT segment_code, segment_key FROM dw.dim_segment")
    val weatherMap = loadKeyMap("SELECT weather_code, weather_key FROM dw.dim_weather")

    // Load active event windows to reflect seasonal/momentary surges in ETL
    val activeEvents = Database.withConnection { conn =>
      Using.resource(
        conn.prepareStatement(
          "SELECT theme_code, start_date, end_date, boost FROM dw.dss_events WHERE is_enabled = TRUE"
        )
      ) { ps =>
        Using.resource(ps.executeQuery()) { rs =>
          val buf = ArrayBuffer.empty[(String, LocalDate, LocalDate, Double)]
          while rs.next() do
            buf += ((
              rs.getString("theme_code"),
              rs.getDate("start_date").toLocalDate,
              rs.getDate("end_date").toLocalDate,
              rs.getDouble("boost")
            ))
          buf.toSeq
        }
      }
    }

    // Aggregate real Kaggle metrics per theme
    val themeStats = themes.map { th =>
      val rx = buildKeywordRegex(th.themeCode, th.primaryKeywords)
      val matched = reviews.filter(r => rx.findFirstIn(s"${r.descriptions} ${r.nameHotel}").isDefined)
      val effective = if matched.nonEmpty then matched else reviews
      val mentionCount = matched.size
      val avgRating = effective.map(_.rating).sum / effective.size
      val posRatio = effective.count(_.rating >= 8.0).toDouble / effective.size
      val mentionShare = mentionCount.toDouble / reviews.size
      // Booking rating is 1..10 (Da Lat observed 4..10); normalize smoothly into [0, 1]
      val baseSentiment = clamp01(0.65 * ((avgRating - 4.0) / 6.0) + 0.35 * posRatio + 0.25)
      (th, mentionCount, round4(posRatio), round2(avgRating), baseSentiment, mentionShare)
    }

    themeStats.zipWithIndex.foreach { case ((th, cnt, posRatio, avgR, baseSent, _), idx) =>
      val line =
        f"${DemoLog.slate(f"${th.themeCode}%-16s")} sent=${DemoLog.white(f"$baseSent%.3f")} " +
          f"${DemoLog.dim("·")} m=${DemoLog.white(f"$cnt%4d")} ${DemoLog.dim("·")} avg=${DemoLog.white(f"$avgR%.2f")} ${DemoLog.dim("·")} pos=${DemoLog.white(f"${posRatio * 100}%.1f%%")}"
      if idx == themeStats.size - 1 then DemoLog.subLeaf(line) else DemoLog.subBranch(line)
    }

    val totalFactRows = weatherDays.size * themeStats.size
    DemoLog.branch("ETL 5/5", s"Upserting ${DemoLog.white(DemoLog.fmtInt(totalFactRows))} rows ${DemoLog.dim("→ dw.fact_theme_signal")}")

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
        |    trends_recent_7d = EXCLUDED.trends_recent_7d,
        |    trends_seasonal_avg = EXCLUDED.trends_seasonal_avg,
        |    mention_count = EXCLUDED.mention_count,
        |    positive_review_ratio = EXCLUDED.positive_review_ratio,
        |    temp_avg_c = EXCLUDED.temp_avg_c,
        |    precip_mm = EXCLUDED.precip_mm,
        |    source_coverage_flags = EXCLUDED.source_coverage_flags,
        |    etl_batch_ts = CURRENT_TIMESTAMP""".stripMargin

    var upserted = 0
    Database.withTransaction { conn =>
      // Remove prototype sample_seed rows so dw.fact_theme_signal reflects real ETL outputs only
      Using.resource(conn.createStatement()) { st =>
        st.execute("DELETE FROM dw.fact_theme_signal WHERE source_coverage_flags = 'sample_seed'")
      }

      Using.resource(conn.prepareStatement(insertSql)) { ps =>
        for (day, dayIdx) <- weatherDays.zipWithIndex do
          val dateKey = day.obsDate.format(DateTimeFormatter.BASIC_ISO_DATE).toInt
          val weatherKey = weatherMap.getOrElse(day.weatherCode, weatherMap.values.head)
          val isWeekend = day.obsDate.getDayOfWeek.getValue >= 6

          for (th, totalMentions, posRatio, _, baseSent, mentionShare) <- themeStats do
            val segKey = segMap.getOrElse(th.segmentCode, segMap.values.head)
            val wScore = computeWeatherScore(th, day.tempAvgC, day.precipMm)
            val sScore = computeSeasonalScore(th, day.obsDate, mentionShare)

            val eventLift = activeEvents
              .filter { case (tc, sd, ed, _) =>
                tc == th.themeCode && !day.obsDate.isBefore(sd) && !day.obsDate.isAfter(ed)
              }
              .map(_._4)
              .sum

            // Momentary pulse captures weekend demand, weather favorability, and active events
            val pulseWave = 0.05 * math.sin(dayIdx / 4.5 + th.themeKey)
            val weekendLift = if isWeekend then 0.06 else 0.0
            val mScore = clamp01(0.72 * sScore + 0.18 * wScore + weekendLift + pulseWave + eventLift * 0.5)

            // Sentiment fluctuates mildly with weather comfort around the real Kaggle sentiment baseline
            val sentScore = clamp01(baseSent + (wScore - 0.75) * 0.08)
            val defScore = 0.25 * sScore + 0.30 * mScore + 0.25 * sentScore + 0.20 * wScore

            val seasonalTrends = round2(40.0 + sScore * 55.0)
            val recentTrends = round2(seasonalTrends * (0.75 + mScore * 0.55))
            val dailyMentions = math.max(1, math.round(totalMentions.toDouble / weatherDays.size).toInt)

            ps.setInt(1, dateKey)
            ps.setInt(2, th.themeKey)
            ps.setInt(3, segKey)
            ps.setInt(4, weatherKey)
            ps.setDouble(5, round4(sScore))
            ps.setDouble(6, round4(mScore))
            ps.setDouble(7, round4(sentScore))
            ps.setDouble(8, round4(wScore))
            ps.setDouble(9, round4(defScore))
            ps.setDouble(10, recentTrends)
            ps.setDouble(11, seasonalTrends)
            ps.setInt(12, dailyMentions)
            ps.setDouble(13, posRatio)
            ps.setDouble(14, day.tempAvgC)
            ps.setDouble(15, day.precipMm)
            ps.setString(16, "kaggle+open_meteo")
            ps.addBatch()
            upserted += 1
          DemoLog.progress("Building ETL fact batch", (dayIdx + 1).toLong, weatherDays.size.toLong, s"$upserted/$totalFactRows rows")
        DemoLog.finishProgress()
        val (_, execMs) = DemoLog.withSpinner(s"Executing batch upsert of ${DemoLog.fmtInt(upserted)} rows into TiDB...") {
          ps.executeBatch()
        }
        val rowsPerSec = if execMs > 0 then math.round(upserted * 1000.0 / execMs) else upserted.toLong
        DemoLog.subLeaf(s"${DemoLog.green("✓")} Batch committed in ${DemoLog.white(DemoLog.fmtMs(execMs))} ${DemoLog.dim(s"(${DemoLog.fmtInt(rowsPerSec)} rows/s)")}")
      }
    }

    val themeSummary = ujson.Arr.from(themeStats.map { case (th, cnt, posRatio, avgR, baseSent, _) =>
      ujson.Obj(
        "theme_code" -> th.themeCode,
        "kaggle_mentions" -> cnt,
        "avg_rating" -> avgR,
        "positive_review_ratio" -> posRatio,
        "sentiment_score" -> round4(baseSent)
      )
    })

    val etlMs = (System.nanoTime() - etlStart) / 1_000_000L
    DemoLog.branch(
      "DONE",
      s"ETL finished in ${DemoLog.white(DemoLog.fmtMs(etlMs))} ${DemoLog.dim("·")} " +
        s"${DemoLog.white(DemoLog.fmtInt(reviews.size))} reviews ${DemoLog.dim("×")} " +
        s"${DemoLog.white(weatherDays.size.toString)} days ${DemoLog.dim("→")} " +
        s"${DemoLog.green(DemoLog.fmtInt(upserted))} fact rows"
    )

    ujson.Obj(
      "status" -> "completed",
      "dalat_reviews_processed" -> reviews.size,
      "weather_days_processed" -> weatherDays.size,
      "fact_rows_upserted" -> upserted,
      "date_range" -> ujson.Obj("start" -> weatherDays.head.obsDate.toString, "end" -> weatherDays.last.obsDate.toString),
      "themes" -> themeSummary
    )
