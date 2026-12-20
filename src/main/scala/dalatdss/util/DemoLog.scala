package dalatdss.util

import dalatdss.config.AppConfig
import dalatdss.db.Database

import java.io.{FilterReader, PrintStream, Reader}
import java.nio.charset.StandardCharsets
import java.text.{DecimalFormat, DecimalFormatSymbols}
import java.time.LocalTime
import java.time.format.DateTimeFormatter
import java.util.Locale
import java.util.concurrent.atomic.{AtomicBoolean, AtomicInteger}
import scala.util.Using

object DemoLog:
  private val timeFmt: DateTimeFormatter = DateTimeFormatter.ofPattern("HH:mm:ss")
  private val intFmt: DecimalFormat = new DecimalFormat("#,##0", DecimalFormatSymbols.getInstance(Locale.US))
  private val ansiRegex = "\u001b\\[[0-9;]*m".r
  private val lock = new AnyRef
  private val reqCounter = new AtomicInteger(0)
  private val activeReq = new ThreadLocal[Option[String]]:
    override def initialValue(): Option[String] = None

  private val useColor: Boolean =
    val noColor = Option(System.getenv("NO_COLOR")).exists(_.nonEmpty)
    val explicit = Option(System.getenv("DEMO_LOG_COLOR")).map(_.trim.toLowerCase)
    !noColor && !explicit.contains("false")

  private val useLive: Boolean =
    val explicit = Option(System.getenv("DEMO_LOG_LIVE")).map(_.trim.toLowerCase)
    val term = Option(System.getenv("TERM")).map(_.trim.toLowerCase)
    !explicit.contains("false") && !term.contains("dumb")

  // Minimal Slate palette: dim slate gray, crisp white, emerald green, amber yellow, coral red
  private def c(code: String, text: String): String =
    if useColor then s"\u001b[${code}m$text\u001b[0m" else text

  def dim(s: String): String = c("90", s)
  def slate(s: String): String = c("37", s)
  def white(s: String): String = c("97", s)
  def bold(s: String): String = c("1;97", s)
  def green(s: String): String = c("92", s)
  def greenBold(s: String): String = c("1;92", s)
  def yellow(s: String): String = c("93", s)
  def red(s: String): String = c("91", s)
  def redBold(s: String): String = c("1;91", s)

  private def out: PrintStream = System.out

  def configureUtf8Stdout(): Unit =
    try
      Locale.setDefault(Locale.US)
      val utf8 = new PrintStream(System.out, true, StandardCharsets.UTF_8)
      System.setOut(utf8)
    catch case _: Throwable => ()

  def fmtInt(n: Long): String = intFmt.format(n)

  def fmtMs(ms: Long): String =
    if ms < 1000L then s"${ms} ms"
    else f"${ms / 1000.0}%.2f s"

  def fmtBytes(bytes: Long): String =
    if bytes < 1024L then s"$bytes B"
    else if bytes < 1024L * 1024L then f"${bytes / 1024.0}%.1f KB"
    else f"${bytes / (1024.0 * 1024.0)}%.2f MB"

  def maskHost(host: String): String =
    val h = Option(host).getOrElse("").trim
    if h.isEmpty || h == "localhost" || h.matches("""\d+\.\d+\.\d+\.\d+""") then h
    else
      val parts = h.split("\\.")
      if parts.length <= 2 then h
      else
        val head = parts.head.take(4)
        val tail = parts.takeRight(math.min(4, parts.length - 1)).mkString(".")
        s"$head...$tail"

  def bar(ratio: Double, width: Int = 14): String =
    val clamped = math.max(0.0, math.min(1.0, ratio))
    val filled = math.round(clamped * width).toInt
    val empty = width - filled
    white("█" * filled) + dim("░" * empty)

  def deltaStr(d: Double): String =
    if d > 0.0005 then green(f"+$d%.3f")
    else if d < -0.0005 then red(f"$d%.3f")
    else dim(f" $d%.3f")

  def statusBadge(code: Int): String =
    if code >= 200 && code < 300 then
      val text = code match
        case 200 => "200 OK"
        case 201 => "201 CREATED"
        case 204 => "204 NO CONTENT"
        case _   => s"$code OK"
      greenBold(text)
    else if code >= 300 && code < 400 then yellow(s"$code REDIRECT")
    else if code >= 400 && code < 500 then yellow(s"$code CLIENT ERR")
    else redBold(s"$code ERROR")

  def visibleLength(s: String): Int =
    ansiRegex.replaceAllIn(s, "").length

  def padVisible(s: String, width: Int): String =
    val pad = math.max(0, width - visibleLength(s))
    s + (" " * pad)

  def truncateVisible(s: String, maxWidth: Int): String =
    val plain = ansiRegex.replaceAllIn(s, "")
    if plain.length <= maxWidth then s
    else if maxWidth <= 3 then plain.take(maxWidth)
    else plain.take(maxWidth - 3) + "..."

  private def printlnSafe(line: String): Unit =
    lock.synchronized {
      out.println(line)
      out.flush()
    }

  private def clearLiveLineUnsafe(): Unit =
    if useLive then out.print("\r\u001b[2K")

  def clearLiveLine(): Unit =
    if useLive then
      lock.synchronized {
        clearLiveLineUnsafe()
        out.flush()
      }

  def nextRequestId(): String = f"R${reqCounter.incrementAndGet()}%02d"

  def currentRequestId: Option[String] = activeReq.get()

  def withRequestContext[A](reqId: String)(fn: => A): A =
    val prev = activeReq.get()
    activeReq.set(Some(reqId))
    try fn
    finally activeReq.set(prev)

  private def indentPrefix: String =
    if currentRequestId.isDefined then dim("│  ") else "   "

  private def ts: String = dim(LocalTime.now().format(timeFmt))

  def requestStart(reqId: String, source: String, method: String, path: String): Unit =
    val srcTag = source match
      case "UI"  => green("UI ")
      case "CLI" => white("CLI")
      case _     => slate("API")
    printlnSafe("")
    printlnSafe(s"$ts ${dim("╭─")} ${bold(s"[#$reqId]")} ${dim("←")} $srcTag  ${bold(method)} ${white(path)}")

  def requestEnd(reqId: String, statusCode: Int, elapsedMs: Long): Unit =
    printlnSafe(s"$ts ${dim("╰─")} ${bold(s"[#$reqId]")} ${dim("→")} ${statusBadge(statusCode)} ${dim("·")} ${white(fmtMs(elapsedMs))}")

  def requestPreflight(method: String, path: String, statusCode: Int, elapsedMs: Long): Unit =
    printlnSafe(s"$ts ${dim(s"   ·  $method $path -> $statusCode (${elapsedMs} ms)")}")

  def branch(tag: String, message: String): Unit =
    val colouredTag = tag match
      case "ERROR" | "FAIL" => red(f"$tag%-8s")
      case "SKIP" | "WARN"  => yellow(f"$tag%-8s")
      case "DONE" | "OK"    => green(f"$tag%-8s")
      case _                => slate(f"$tag%-8s")
    printlnSafe(s"$ts $indentPrefix${dim("├─")} $colouredTag $message")

  def subBranch(message: String): Unit =
    printlnSafe(s"$ts $indentPrefix${dim("│  ├─")} $message")

  def subLeaf(message: String): Unit =
    printlnSafe(s"$ts $indentPrefix${dim("│  └─")} $message")

  def step(tag: String, message: String): Unit = branch(tag, message)

  def detail(message: String): Unit = subBranch(message)

  def shutdown(message: String): Unit =
    printlnSafe("")
    printlnSafe(s"$ts ${dim("├─")} ${yellow("SHUTDOWN")} $message")

  def withSpinner[A](label: String, prefix: String = "")(fn: => A): (A, Long) =
    val startNanos = System.nanoTime()
    val effectivePrefix = if prefix.nonEmpty then prefix else s"$ts $indentPrefix${dim("├─")} "
    if !useLive then
      val res = fn
      val ms = (System.nanoTime() - startNanos) / 1_000_000L
      (res, ms)
    else
      val frames = Array("⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏")
      val done = new AtomicBoolean(false)
      val thread = new Thread(() => {
        var i = 0
        while !done.get() do
          val elapsedS = (System.nanoTime() - startNanos) / 1_000_000_000.0
          val frame = green(frames(i % frames.length))
          lock.synchronized {
            if !done.get() then
              clearLiveLineUnsafe()
              out.print(f"$effectivePrefix$frame $label ${dim(f"($elapsedS%.1fs)")}")
              out.flush()
          }
          i += 1
          try Thread.sleep(85L)
          catch case _: InterruptedException => ()
      })
      thread.setDaemon(true)
      thread.setName("demolog-spinner")
      thread.start()
      try
        val res = fn
        done.set(true)
        thread.join(250L)
        clearLiveLine()
        val ms = (System.nanoTime() - startNanos) / 1_000_000L
        (res, ms)
      catch
        case e: Throwable =>
          done.set(true)
          thread.join(250L)
          clearLiveLine()
          throw e

  def progress(label: String, current: Long, total: Long, suffix: String = "", width: Int = 20): Unit =
    if !useLive then return
    val ratio = if total > 0L then math.min(1.0, current.toDouble / total.toDouble) else 0.0
    val pct = math.round(ratio * 100.0).toInt
    val extra = if suffix.nonEmpty then s" ${dim("·")} ${slate(suffix)}" else ""
    val line = f"$ts $indentPrefix${dim("│  ")}${bar(ratio, width)} ${white(f"$pct%3d%%")} ${slate(label)}$extra"
    lock.synchronized {
      clearLiveLineUnsafe()
      out.print(line)
      out.flush()
    }

  def finishProgress(): Unit = clearLiveLine()

  /** Wraps a Reader to emit live byte/char progress during JDBC COPY streaming. */
  def countingReader(delegate: Reader, totalBytes: Long, label: String): Reader =
    val startNanos = System.nanoTime()
    var bytesSoFar = 0L
    var lastPrintMs = 0L
    new FilterReader(delegate):
      private def report(force: Boolean = false): Unit =
        val nowMs = (System.nanoTime() - startNanos) / 1_000_000L
        if force || nowMs - lastPrintMs >= 90L then
          lastPrintMs = nowMs
          val secs = math.max(0.05, nowMs / 1000.0)
          val rate = fmtBytes((bytesSoFar / secs).toLong) + "/s"
          progress(label, bytesSoFar, totalBytes, s"${fmtBytes(bytesSoFar)} / ${fmtBytes(totalBytes)} @ $rate")

      override def read(cbuf: Array[Char], off: Int, len: Int): Int =
        val n = super.read(cbuf, off, len)
        if n > 0 then
          bytesSoFar += n.toLong
          report()
        else report(force = true)
        n

      override def read(): Int =
        val ch = super.read()
        if ch >= 0 then
          bytesSoFar += 1L
          report()
        ch

  def drawBox(title: String, lines: Seq[String], width: Int = 84): Unit =
    val inner = width - 4
    val top =
      if title.nonEmpty then
        val t = s" $title "
        val dashes = math.max(1, width - 3 - t.length)
        dim("╭─") + bold(t) + dim("─" * dashes + "╮")
      else dim("╭" + ("─" * (width - 2)) + "╮")
    val bottom = dim("╰" + ("─" * (width - 2)) + "╯")
    lock.synchronized {
      out.println(top)
      lines.foreach { raw =>
        val fitted = padVisible(truncateVisible(raw, inner), inner)
        out.println(s"${dim("│")} $fitted ${dim("│")}")
      }
      out.println(bottom)
      out.flush()
    }

  def section(title: String, width: Int = 84): Unit =
    printlnSafe("")
    printlnSafe(bold(s"▸ $title") + " " + dim("─" * math.max(4, width - title.length - 3)))

  def printStartupReport(cfg: AppConfig): Unit =
    val w = 84
    val maskedDbHost = maskHost(cfg.dbHost)
    val kaggleAuth =
      if cfg.kaggleKey.nonEmpty then green("API key configured")
      else yellow("public mode (no key)")
    val kaggleSlug = if cfg.kaggleDataset.nonEmpty then cfg.kaggleDataset else "(not set)"
    val scalaVer = "3.10.0"
    val jvmVer = System.getProperty("java.version", "?")

    printlnSafe("")
    drawBox(
      "",
      Seq(
        bold("DA LAT OTA CAMPAIGN DSS") + dim("  ·  ") + slate("Scala 3 Data Warehouse Backend"),
        dim(s"Scala $scalaVer | JVM $jvmVer | Cask 0.11.3 | HikariCP | PG JDBC | Spark 4.2")
      ),
      w
    )

    // Config
    section("RUNTIME CONFIG", w)
    printlnSafe(s"  ${dim("Target DB   :")} ${white(s"$maskedDbHost:${cfg.dbPort}/${cfg.dbName}")} ${dim(s"(ssl=${cfg.dbSslMode})")}")
    printlnSafe(s"  ${dim("API Bind    :")} ${white(s"http://${cfg.apiHost}:${cfg.apiPort}")}")
    printlnSafe(s"  ${dim("Kaggle Slug :")} ${white(kaggleSlug)} ${dim("·")} $kaggleAuth")
    printlnSafe(s"  ${dim("Raw Cache   :")} ${dim(cfg.rawDataDir.toAbsolutePath.normalize().toString)}")

    // DB Handshake with spinner
    section("TIDB / POSTGRESQL HANDSHAKE", w)
    try
      val (info, rttMs) = withSpinner("Connecting to TiDB Cloud PostgreSQL...", prefix = "  ") {
        Database.withConnection { conn =>
          Using.resource(conn.createStatement()) { st =>
            Using.resource(st.executeQuery("SELECT version(), current_database()")) { rs =>
              if rs.next() then (rs.getString(1), rs.getString(2))
              else ("unknown", cfg.dbName)
            }
          }
        }
      }
      printlnSafe(s"  ${greenBold("● CONNECTED")} ${dim("·")} ${white(fmtMs(rttMs))} ${dim("·")} db=${white(info._2)}")
      printlnSafe(s"  ${dim("Engine      :")} ${slate(truncateVisible(info._1, w - 16))}")

      Database.withConnection { conn =>
        Using.resource(conn.createStatement()) { st =>
          // Star schema table boxes
          section("STAR SCHEMA SNAPSHOT (raw / dw)", w)
          val tables = listSchemaTables(st)
          val rawList = tables.filter(_._1 == "raw").map { case (s, t) => (t, safeCount(st, s, t)) }
          val dwList = tables.filter(_._1 == "dw").map { case (s, t) => (t, safeCount(st, s, t)) }
          val maxRows = math.max(rawList.size, dwList.size)
          val leftW = 39
          val rightW = 38
          val header =
            padVisible(bold("RAW LAYER") + dim(s" (${rawList.size} tables)"), leftW) +
              dim(" │ ") +
              padVisible(bold("DW STAR SCHEMA") + dim(s" (${dwList.size} tables)"), rightW)
          val sep = dim("─" * leftW + "─┼─" + "─" * rightW)
          val boxRows = (0 until maxRows).map { idx =>
            val left =
              if idx < rawList.size then
                val (n, cnt) = rawList(idx)
                val cntStr = if cnt >= 0 then fmtInt(cnt) else "?"
                padVisible(slate(truncateVisible(n, 29)), 30) + white(f"$cntStr%9s")
              else ""
            val right =
              if idx < dwList.size then
                val (n, cnt) = dwList(idx)
                val cntStr = if cnt >= 0 then fmtInt(cnt) else "?"
                padVisible(slate(truncateVisible(n, 28)), 29) + white(f"$cntStr%9s")
              else ""
            padVisible(left, leftW) + dim(" │ ") + padVisible(right, rightW)
          }
          drawBox("", Seq(header, sep) ++ boxRows, w)

          // Ingestion Audit timeline
          section("KAGGLE INGESTION HISTORY (raw.ingest_audit)", w)
          printIngestAuditTable(st)

          // Active Signal Profile & Balanced Weights (numeric only)
          section("ACTIVE ETL & DSS PROFILE", w)
          printEtlAndWeightProfile(st)
        }
      }
    catch
      case e: Throwable =>
        printlnSafe(s"  ${redBold("● CONNECTION FAILED")} ${dim("·")} ${red(Option(e.getMessage).getOrElse(e.getClass.getSimpleName))}")
        printlnSafe(s"  ${yellow("Server will still start; verify .env and check GET /health.")}")

    // Endpoints + READY footer
    section("REST ENDPOINTS", w)
    val endpoints = Seq(
      ("GET ", "/health", "Live TiDB ping & engine metadata"),
      ("GET ", "/api/ingest/audit", "Kaggle ingestion audit log"),
      ("POST", "/api/ingest/kaggle", "Download Kaggle CSV → raw (JDBC COPY)"),
      ("POST", "/api/ingest/open-meteo", "Sync Da Lat weather → raw & dim_date"),
      ("POST", "/api/etl/run", "Run ETL → dw.fact_theme_signal"),
      ("GET ", "/api/dss/ui-bootstrap", "Full live dataset for Qt 6 QML UI"),
      ("POST", "/api/dss/what-if", "SQL What-If ranking & backup theme")
    )
    endpoints.foreach { case (m, p, d) =>
      printlnSafe(s"  ${white(m)}  ${bold(f"$p%-24s")} ${dim(d)}")
    }

    printlnSafe("")
    drawBox(
      "",
      Seq(
        s"${greenBold("● READY")}  Scala 3 Backend listening on ${bold(s"http://${cfg.apiHost}:${cfg.apiPort}")}",
        dim("Waiting for requests from Qt 6 QML UI or CLI...  (Ctrl+C to stop)")
      ),
      w
    )
    printlnSafe("")

  private def listSchemaTables(st: java.sql.Statement): List[(String, String)] =
    Using.resource(
      st.executeQuery(
        """SELECT table_schema, table_name
          |FROM information_schema.tables
          |WHERE table_schema IN ('raw', 'dw')
          |ORDER BY table_schema, table_name""".stripMargin
      )
    ) { rs =>
      Iterator.continually(rs).takeWhile(_.next()).map(r => (r.getString(1), r.getString(2))).toList
    }

  private def safeCount(st: java.sql.Statement, schema: String, table: String): Long =
    try
      Using.resource(st.executeQuery(s"""SELECT COUNT(*) FROM "$schema"."$table"""")) { rs =>
        if rs.next() then rs.getLong(1) else 0L
      }
    catch case _: Throwable => -1L

  private def printIngestAuditTable(st: java.sql.Statement): Unit =
    try
      Using.resource(
        st.executeQuery(
          """SELECT batch_id, ingested_at, dataset_slug, file_name, row_count, status, COALESCE(message, '')
            |FROM raw.ingest_audit
            |ORDER BY batch_id DESC
            |LIMIT 5""".stripMargin
        )
      ) { rs =>
        val rows = Iterator
          .continually(rs)
          .takeWhile(_.next())
          .map { r =>
            val id = s"#${r.getLong(1)}"
            val tsStr = Option(r.getString(2)).getOrElse("").take(19)
            val slug = truncateVisible(Option(r.getString(3)).getOrElse(""), 36)
            val cnt = fmtInt(r.getLong(5))
            val status = Option(r.getString(6)).getOrElse("unknown")
            val badgeStr =
              if status == "success" then green("OK  ")
              else if status == "failed" then red("FAIL")
              else yellow(f"${status.take(4).toUpperCase}%-4s")
            s"  ${bold(f"$id%-4s")} ${dim(f"$tsStr%-19s")} ${slate(f"$slug%-36s")} ${white(f"$cnt%7s")} ${dim("rows")}  $badgeStr"
          }
          .toList
        if rows.isEmpty then printlnSafe(s"  ${dim("(no Kaggle ingestion batches yet)")}")
        else rows.foreach(printlnSafe)
      }
    catch case _: Throwable => printlnSafe(s"  ${dim("(raw.ingest_audit not initialized yet)")}")

  private def printEtlAndWeightProfile(st: java.sql.Statement): Unit =
    try
      val totalKaggle = safeCount(st, "raw", "kaggle_hotels_users_ratings")
      val dalatRows =
        Using.resource(
          st.executeQuery("SELECT COUNT(*) FROM raw.kaggle_hotels_users_ratings WHERE location = 'Đà Lạt'")
        )(rs => if rs.next() then rs.getLong(1) else 0L)
      val weatherDays = safeCount(st, "raw", "open_meteo_daily")
      val factCount = safeCount(st, "dw", "fact_theme_signal")
      printlnSafe(
        s"  ${dim("Funnel   :")} ${white(fmtInt(totalKaggle))} ${slate("Kaggle")} ${dim("→")} " +
          s"${white(fmtInt(dalatRows))} ${slate("Da Lat")} ${dim("×")} " +
          s"${white(fmtInt(weatherDays))} ${slate("days")} ${dim("→")} " +
          s"${greenBold(fmtInt(factCount))} ${slate("fact rows")}"
      )
    catch case _: Throwable => printlnSafe(s"  ${dim("Funnel   : raw tables not populated yet")}")

    try
      Using.resource(
        st.executeQuery(
          """SELECT MIN(d.full_date), MAX(d.full_date), MIN(f.source_coverage_flags)
            |FROM dw.fact_theme_signal f
            |JOIN dw.dim_date d ON d.date_key = f.date_key""".stripMargin
        )
      ) { rs =>
        if rs.next() && rs.getString(1) != null then
          printlnSafe(
            s"  ${dim("Window   :")} ${white(s"${rs.getString(1)} → ${rs.getString(2)}")} ${dim("·")} source=${green(Option(rs.getString(3)).getOrElse("?"))}"
          )
      }
    catch case _: Throwable => ()

    try
      Using.resource(
        st.executeQuery(
          """SELECT t.theme_code, SUM(f.mention_count) AS m, ROUND(AVG(f.positive_review_ratio)::numeric, 3) AS pos
            |FROM dw.fact_theme_signal f
            |JOIN dw.dim_theme t ON t.theme_key = f.theme_key
            |GROUP BY t.theme_code
            |ORDER BY m DESC
            |LIMIT 6""".stripMargin
        )
      ) { rs =>
        val themes = Iterator
          .continually(rs)
          .takeWhile(_.next())
          .map(r => (r.getString(1), r.getLong(2), r.getDouble(3)))
          .toList
        if themes.nonEmpty then
          printlnSafe(s"  ${dim("Themes   :")}")
          themes.foreach { case (code, m, pos) =>
            printlnSafe(
              f"    ${slate(f"$code%-16s")} ${white(f"${fmtInt(m)}%6s")} ${dim("mentions")}  ${dim("pos=")}${white(f"${pos * 100}%.1f%%")}"
            )
          }
      }
    catch case _: Throwable => ()

    try
      Using.resource(
        st.executeQuery(
          "SELECT w1_seasonal, w2_momentary, w3_sentiment, w4_weather FROM dw.dss_model_weights WHERE profile_name = 'balanced'"
        )
      ) { rs =>
        if rs.next() then
          val w1 = rs.getDouble(1)
          val w2 = rs.getDouble(2)
          val w3 = rs.getDouble(3)
          val w4 = rs.getDouble(4)
          printlnSafe(s"  ${dim("Balanced :")}")
          Seq(
            ("w1 seasonal", w1),
            ("w2 momentary", w2),
            ("w3 sentiment", w3),
            ("w4 weather", w4)
          ).foreach { case (lbl, v) =>
            printlnSafe(f"    ${slate(f"$lbl%-16s")} ${white(f"$v%.4f")}")
          }
      }
    catch case _: Throwable => ()
