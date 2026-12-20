package dalatdss.services

import dalatdss.db.Database
import dalatdss.util.DemoLog

import java.net.URI
import java.net.http.{HttpClient, HttpRequest, HttpResponse}
import java.sql.Date as SqlDate
import java.time.{Duration, LocalDate}
import java.time.format.DateTimeFormatter
import java.time.temporal.WeekFields
import scala.util.Using

object WeatherSyncService:
  private val DaLatLat = 11.9404
  private val DaLatLon = 108.4583
  private val httpClient = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(15)).build()

  private val MonthNames = Array(
    "", "January", "February", "March", "April", "May", "June",
    "July", "August", "September", "October", "November", "December"
  )
  private val DayNames = Array("Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday")

  private def seasonTag(d: LocalDate): String =
    d.getMonthValue match
      case 11 | 12 | 1      => "winter_peak"
      case 2 | 3 | 4        => "spring_dry"
      case 5 | 6 | 7 | 8 | 9 | 10 => "rainy_green"
      case _                => "shoulder"

  private def isHolidayWindow(d: LocalDate): Boolean =
    val m = d.getMonthValue
    val day = d.getDayOfMonth
    (m == 12 && day >= 20) || (m == 1 && day <= 5) || (m == 4 && day >= 28)

  def classifyWeatherCode(tempAvgC: Double, precipMm: Double): String =
    if precipMm >= 8.0 then "heavy_rain"
    else if precipMm >= 2.0 then "mist_drizzle"
    else if tempAvgC < 17.0 then "crisp_dry"
    else "cool_clear"

  def upsertDimDates(dates: Seq[LocalDate]): Unit =
    if dates.isEmpty then return
    val sql =
      """INSERT INTO dw.dim_date (
        |    date_key, full_date, day_of_week, day_name, week_of_year,
        |    month_num, month_name, quarter_num, year_num,
        |    is_weekend, is_holiday_window, season_tag
        |) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        |ON CONFLICT (date_key) DO NOTHING""".stripMargin

    Database.withTransaction { conn =>
      Using.resource(conn.prepareStatement(sql)) { ps =>
        for d <- dates do
          val dateKey = d.format(DateTimeFormatter.BASIC_ISO_DATE).toInt
          val dow = d.getDayOfWeek.getValue
          val isoWeek = d.get(WeekFields.ISO.weekOfWeekBasedYear())
          ps.setInt(1, dateKey)
          ps.setDate(2, SqlDate.valueOf(d))
          ps.setShort(3, dow.toShort)
          ps.setString(4, DayNames(dow - 1))
          ps.setShort(5, isoWeek.toShort)
          ps.setShort(6, d.getMonthValue.toShort)
          ps.setString(7, MonthNames(d.getMonthValue))
          ps.setShort(8, ((d.getMonthValue - 1) / 3 + 1).toShort)
          ps.setShort(9, d.getYear.toShort)
          ps.setBoolean(10, dow >= 6)
          ps.setBoolean(11, isHolidayWindow(d))
          ps.setString(12, seasonTag(d))
          ps.addBatch()
        ps.executeBatch()
      }
    }

  def syncOpenMeteo(startDate: LocalDate, endDate: LocalDate): ujson.Obj =
    val today = LocalDate.now()
    val effectiveEnd = if endDate.isAfter(today) then today else endDate
    if effectiveEnd.isBefore(startDate) then
      return ujson.Obj(
        "rows_synced" -> 0,
        "start_date" -> startDate.toString,
        "end_date" -> endDate.toString
      )

    val uri = URI.create(
      s"https://archive-api.open-meteo.com/v1/archive?latitude=$DaLatLat&longitude=$DaLatLon" +
        s"&start_date=${startDate}&end_date=${effectiveEnd}" +
        "&daily=temperature_2m_mean,precipitation_sum&timezone=Asia%2FHo_Chi_Minh"
    )
    val req = HttpRequest.newBuilder(uri).timeout(Duration.ofSeconds(20)).GET().build()
    val (resp, apiMs) = DemoLog.withSpinner(s"Fetching Open-Meteo Da Lat weather ($startDate → $effectiveEnd)...") {
      httpClient.send(req, HttpResponse.BodyHandlers.ofString())
    }
    if resp.statusCode() >= 400 then
      throw new RuntimeException(s"Open-Meteo API returned HTTP ${resp.statusCode()}: ${resp.body()}")

    val json = ujson.read(resp.body())
    val daily = json("daily")
    val datesArr = daily("time").arr.map(_.str)
    val tempsArr = daily("temperature_2m_mean").arr
    val precipsArr = daily("precipitation_sum").arr

    val rows = datesArr.indices.map { i =>
      val obsDate = LocalDate.parse(datesArr(i))
      val tC =
        if tempsArr(i).isNull then 17.0
        else BigDecimal(tempsArr(i).num).setScale(1, BigDecimal.RoundingMode.HALF_UP).toDouble
      val pMm =
        if precipsArr(i).isNull then 0.0
        else BigDecimal(precipsArr(i).num).setScale(1, BigDecimal.RoundingMode.HALF_UP).toDouble
      (obsDate, tC, pMm, classifyWeatherCode(tC, pMm))
    }

    val minT = if rows.nonEmpty then rows.map(_._2).min else 0.0
    val maxT = if rows.nonEmpty then rows.map(_._2).max else 0.0
    val avgT = if rows.nonEmpty then rows.map(_._2).sum / rows.size else 0.0
    val rainyDays = rows.count(_._3 >= 2.0)
    DemoLog.branch("WEATHER", s"Open-Meteo fetched ${DemoLog.white(s"${rows.size} days")} ($startDate → $effectiveEnd) in ${DemoLog.fmtMs(apiMs)}")
    DemoLog.subBranch(f"Temp ${minT}%.1f–${maxT}%.1f°C (avg ${avgT}%.1f°C) · rainy days (≥2mm): $rainyDays/${rows.size}")

    val dbStart = System.nanoTime()
    Database.withTransaction { conn =>
      Using.resource(conn.createStatement()) { stmt =>
        stmt.execute(
          """CREATE TABLE IF NOT EXISTS raw.open_meteo_daily (
            |    obs_date     DATE PRIMARY KEY,
            |    temp_avg_c   NUMERIC(4,1),
            |    precip_mm    NUMERIC(5,1),
            |    weather_code VARCHAR(32),
            |    fetched_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
            |)""".stripMargin
        )
      }
      Using.resource(
        conn.prepareStatement(
          """INSERT INTO raw.open_meteo_daily (obs_date, temp_avg_c, precip_mm, weather_code)
            |VALUES (?, ?, ?, ?)
            |ON CONFLICT (obs_date) DO UPDATE SET
            |    temp_avg_c = EXCLUDED.temp_avg_c,
            |    precip_mm = EXCLUDED.precip_mm,
            |    weather_code = EXCLUDED.weather_code,
            |    fetched_at = CURRENT_TIMESTAMP""".stripMargin
        )
      ) { ps =>
        for (obsDate, tC, pMm, wCode) <- rows do
          ps.setDate(1, SqlDate.valueOf(obsDate))
          ps.setDouble(2, tC)
          ps.setDouble(3, pMm)
          ps.setString(4, wCode)
          ps.addBatch()
        ps.executeBatch()
      }
    }

    upsertDimDates(rows.map(_._1))
    val dbMs = (System.nanoTime() - dbStart) / 1_000_000L
    DemoLog.subLeaf(s"${DemoLog.green("✓")} Upserted ${DemoLog.white(rows.size.toString)} rows → ${DemoLog.dim("raw.open_meteo_daily & dw.dim_date")} (${DemoLog.fmtMs(dbMs)})")
    ujson.Obj(
      "rows_synced" -> rows.size,
      "start_date" -> startDate.toString,
      "end_date" -> effectiveEnd.toString
    )
