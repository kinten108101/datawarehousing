package dalatdss

import cask.model.Response
import dalatdss.config.AppConfig
import dalatdss.db.Database
import dalatdss.services.{DssService, EtlService, KaggleIngestService, WeatherSyncService}
import dalatdss.util.DemoLog

import java.time.LocalDate

object Main extends cask.MainRoutes:
  private val cfg = AppConfig.load

  override def host: String = cfg.apiHost
  override def port: Int = cfg.apiPort

  private val corsHeaders = Seq(
    "Content-Type" -> "application/json; charset=utf-8",
    "Access-Control-Allow-Origin" -> "*",
    "Access-Control-Allow-Methods" -> "GET, POST, PUT, PATCH, DELETE, OPTIONS",
    "Access-Control-Allow-Headers" -> "Content-Type, Authorization"
  )

  private def jsonOk(payload: ujson.Value, statusCode: Int = 200): Response[String] =
    cask.Response(ujson.write(payload), statusCode = statusCode, headers = corsHeaders)

  private def jsonErr(message: String, statusCode: Int = 400): Response[String] =
    cask.Response(ujson.write(ujson.Obj("detail" -> message)), statusCode = statusCode, headers = corsHeaders)

  private def safeJson(statusOnIllegal: Int = 400)(fn: => Response[String]): Response[String] =
    try fn
    catch
      case e: IllegalArgumentException => jsonErr(e.getMessage, statusOnIllegal)
      case e: java.util.NoSuchElementException => jsonErr(s"Missing required field: ${e.getMessage}", 400)
      case e: Throwable => jsonErr(Option(e.getMessage).getOrElse(e.getClass.getSimpleName), 500)

  private def parseBody(req: cask.Request): ujson.Value =
    val raw = req.text()
    if raw.trim.isEmpty then ujson.Obj() else ujson.read(raw)

  @cask.get("/")
  def root(): Response[String] =
    jsonOk(ujson.Obj("service" -> "dalat-dss-scala-backend", "status" -> "running"))

  @cask.get("/health")
  def health(): Response[String] =
    try jsonOk(DssService.health())
    catch case e: Throwable => jsonErr(s"Database connection failed: ${e.getMessage}", 503)

  @cask.post("/api/db/init")
  def initDb(seed: Boolean = true): Response[String] =
    safeJson() {
      val tables = Database.initDatabase(seed = seed).map { case (schema, name) =>
        ujson.Obj("table_schema" -> schema, "table_name" -> name)
      }
      jsonOk(ujson.Obj("status" -> "initialized", "tables" -> ujson.Arr.from(tables)))
    }

  @cask.post("/api/dw/seed-sample")
  def seedSample(): Response[String] =
    safeJson() {
      val count = DssService.seedSampleFacts()
      jsonOk(ujson.Obj("status" -> "seeded", "fact_rows_upserted" -> count))
    }

  @cask.post("/api/etl/run")
  def runEtl(req: cask.Request): Response[String] =
    safeJson() {
      val body = parseBody(req).obj
      val start = body.get("start_date").filter(!_.isNull).map(v => LocalDate.parse(v.str)).getOrElse(LocalDate.of(2026, 10, 1))
      val end = body.get("end_date").filter(!_.isNull).map(v => LocalDate.parse(v.str)).getOrElse(LocalDate.now())
      jsonOk(EtlService.runFullEtl(start, end))
    }

  @cask.get("/api/dss/ui-bootstrap")
  def dssUiBootstrap(auto_etl: Boolean = true): Response[String] =
    safeJson()(jsonOk(DssService.uiBootstrap(autoEtlIfEmpty = auto_etl)))

  @cask.post("/api/ingest/kaggle")
  def ingestKaggle(req: cask.Request): Response[String] =
    safeJson() {
      val body = parseBody(req).obj
      val slug = body.get("dataset_slug").filter(!_.isNull).map(_.str)
      val force = body.get("force_refresh").exists(_.bool)
      val truncate = body.get("truncate_before_load").forall(_.bool)
      jsonOk(KaggleIngestService.ingestDataset(slug, force, truncate))
    }

  @cask.get("/api/ingest/audit")
  def ingestAudit(limit: Int = 30): Response[String] =
    safeJson() {
      val bounded = math.max(1, math.min(200, limit))
      jsonOk(DssService.listIngestAudit(bounded))
    }

  @cask.post("/api/ingest/open-meteo")
  def ingestOpenMeteo(req: cask.Request): Response[String] =
    safeJson(502) {
      val body = parseBody(req).obj
      val start = body.get("start_date").filter(!_.isNull).map(v => LocalDate.parse(v.str)).getOrElse(LocalDate.of(2026, 10, 1))
      val end = body.get("end_date").filter(!_.isNull).map(v => LocalDate.parse(v.str)).getOrElse(LocalDate.now())
      jsonOk(WeatherSyncService.syncOpenMeteo(start, end))
    }

  @cask.get("/api/dss/snapshot")
  def dssSnapshot(): Response[String] =
    safeJson()(jsonOk(DssService.snapshot()))

  @cask.post("/api/dss/what-if")
  def dssWhatIf(req: cask.Request): Response[String] =
    safeJson()(jsonOk(DssService.runWhatIf(parseBody(req))))

  @cask.get("/api/dss/themes/:themeCode/series")
  def dssThemeSeries(themeCode: String, start_date: Option[String] = None, end_date: Option[String] = None): Response[String] =
    safeJson() {
      val s = start_date.filter(_.nonEmpty).map(LocalDate.parse)
      val e = end_date.filter(_.nonEmpty).map(LocalDate.parse)
      jsonOk(DssService.themeSeries(themeCode, s, e))
    }

  @cask.post("/api/dss/themes")
  def dssCreateTheme(req: cask.Request): Response[String] =
    safeJson()(jsonOk(DssService.createTheme(parseBody(req)), statusCode = 201))

  @cask.patch("/api/dss/themes/:themeCode/toggle")
  def dssToggleTheme(themeCode: String): Response[String] =
    safeJson() {
      DssService.toggleTheme(themeCode) match
        case Some(updated) => jsonOk(updated)
        case None          => jsonErr(s"Theme '$themeCode' not found.", 404)
    }

  @cask.post("/api/dss/events")
  def dssCreateEvent(req: cask.Request): Response[String] =
    safeJson()(jsonOk(DssService.createEvent(parseBody(req))))

  @cask.patch("/api/dss/events/:eventCode/toggle")
  def dssToggleEvent(eventCode: String): Response[String] =
    safeJson() {
      DssService.toggleEvent(eventCode) match
        case Some(updated) => jsonOk(updated)
        case None          => jsonErr(s"Event '$eventCode' not found.", 404)
    }

  @cask.put("/api/dss/weights")
  def dssUpdateWeights(req: cask.Request): Response[String] =
    safeJson()(jsonOk(DssService.updateWeights(parseBody(req))))

  @cask.post("/api/dss/feedback")
  def dssFeedback(req: cask.Request): Response[String] =
    safeJson()(jsonOk(DssService.recordFeedback(parseBody(req))))

  override def defaultHandler: io.undertow.server.HttpHandler =
    val next = super.defaultHandler
    (exchange: io.undertow.server.HttpServerExchange) =>
      val startNanos = System.nanoTime()
      val method = exchange.getRequestMethod.toString
      val path = exchange.getRequestPath
      val qs = Option(exchange.getQueryString).filter(_.nonEmpty).map(q => s"?$q").getOrElse("")
      val ua = Option(exchange.getRequestHeaders.getFirst("User-Agent")).getOrElse("").toLowerCase
      val source =
        if ua.contains("powershell") || ua.contains("curl") || ua.contains("httpie") || ua.contains("wget") then "CLI"
        else if path == "/api/dss/ui-bootstrap" || ua.contains("qt") || ua.contains("qml") || ua.contains("pyside") || ua.contains("mozilla") then "UI"
        else "API"

      if exchange.getRequestMethod.equalToString("OPTIONS") then
        exchange.setStatusCode(204)
        corsHeaders.foreach { case (k, v) =>
          exchange.getResponseHeaders.put(io.undertow.util.HttpString(k), v)
        }
        val elapsedMs = (System.nanoTime() - startNanos) / 1_000_000L
        DemoLog.requestPreflight(method, s"$path$qs", 204, elapsedMs)
        exchange.endExchange()
      else
        val reqId = DemoLog.nextRequestId()
        DemoLog.requestStart(reqId, source, method, s"$path$qs")
        exchange.addExchangeCompleteListener((ex, cb) =>
          val elapsedMs = (System.nanoTime() - startNanos) / 1_000_000L
          DemoLog.requestEnd(reqId, ex.getStatusCode, elapsedMs)
          cb.proceed()
        )
        DemoLog.withRequestContext(reqId) {
          next.handleRequest(exchange)
        }

  override def main(args: Array[String]): Unit =
    DemoLog.configureUtf8Stdout()
    val latch = new java.util.concurrent.CountDownLatch(1)
    Runtime.getRuntime.addShutdownHook(new Thread(() => {
      DemoLog.shutdown("Closing TiDB / PostgreSQL connection pool...")
      try Database.close()
      finally latch.countDown()
    }))
    DemoLog.printStartupReport(cfg)
    super.main(args)
    latch.await()

  initialize()
