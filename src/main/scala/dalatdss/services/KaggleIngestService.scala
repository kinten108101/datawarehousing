package dalatdss.services

import dalatdss.config.AppConfig
import dalatdss.db.Database
import dalatdss.util.DemoLog
import org.apache.commons.csv.{CSVFormat, CSVParser}
import org.postgresql.PGConnection

import java.io.{BufferedReader, FileInputStream, InputStreamReader}
import java.net.URI
import java.net.http.{HttpClient, HttpRequest, HttpResponse}
import java.nio.charset.StandardCharsets
import java.nio.file.{Files, Path, StandardCopyOption}
import java.time.Duration
import java.util.Base64
import java.util.zip.ZipInputStream
import scala.collection.mutable
import scala.jdk.CollectionConverters.*
import scala.util.Using

object KaggleIngestService:
  private val authHttpClient = HttpClient
    .newBuilder()
    .followRedirects(HttpClient.Redirect.NEVER)
    .connectTimeout(Duration.ofSeconds(20))
    .build()

  private val downloadHttpClient = HttpClient
    .newBuilder()
    .followRedirects(HttpClient.Redirect.ALWAYS)
    .connectTimeout(Duration.ofSeconds(20))
    .build()

  private def normalizeSlug(raw: String): String =
    val trimmed = raw.trim
    val marker = "kaggle.com/datasets/"
    val idx = trimmed.indexOf(marker)
    val extracted =
      if idx >= 0 then trimmed.substring(idx + marker.length)
      else trimmed
    val parts = extracted.split("/").filter(_.nonEmpty)
    if parts.length >= 2 then s"${parts(0)}/${parts(1)}" else extracted

  private def sanitizeIdentifier(raw: String, prefix: String = ""): String =
    val cleaned = raw.trim.toLowerCase.replaceAll("[^a-zA-Z0-9_]+", "_").replaceAll("^_+|_+$", "")
    val nonEmpty = if cleaned.isEmpty then "col" else cleaned
    val safeStart = if nonEmpty.head.isDigit then s"c_$nonEmpty" else nonEmpty
    val full = s"$prefix$safeStart"
    full.take(60)

  private def dedupeColumns(headers: Seq[String]): Seq[String] =
    val seen = mutable.Map.empty[String, Int]
    headers.map { h =>
      val cleanHeader = h.stripPrefix("\uFEFF")
      val base0 = sanitizeIdentifier(cleanHeader)
      val base = if base0 == "_ingested_at" || base0 == "_source_file" then s"src_$base0" else base0
      val count = seen.getOrElse(base, 0)
      seen(base) = count + 1
      if count == 0 then base else s"${base}_$count"
    }

  private def quoteIdent(ident: String): String =
    "\"" + ident.replace("\"", "\"\"") + "\""

  private def alreadyIngested(datasetSlug: String): Boolean =
    Database.withConnection { conn =>
      Using.resource(
        conn.prepareStatement(
          "SELECT 1 FROM raw.ingest_audit WHERE dataset_slug = ? AND status = 'success' LIMIT 1"
        )
      ) { ps =>
        ps.setString(1, datasetSlug)
        Using.resource(ps.executeQuery())(_.next())
      }
    }

  private def recordAudit(
    datasetSlug: String,
    fileName: String,
    targetTable: String,
    rowCount: Long,
    status: String,
    message: String = ""
  ): Unit =
    Database.withConnection { conn =>
      Using.resource(
        conn.prepareStatement(
          """INSERT INTO raw.ingest_audit (dataset_slug, file_name, target_table, row_count, status, message)
            |VALUES (?, ?, ?, ?, ?, ?)""".stripMargin
        )
      ) { ps =>
        ps.setString(1, datasetSlug)
        ps.setString(2, fileName)
        ps.setString(3, targetTable)
        ps.setLong(4, rowCount)
        ps.setString(5, status)
        ps.setString(6, if message.nonEmpty then message else null)
        ps.executeUpdate()
      }
    }

  private def downloadAndUnzip(datasetSlug: String, cfg: AppConfig): Path =
    val parts = datasetSlug.split("/", 2)
    if parts.length != 2 || parts(0).isEmpty || parts(1).isEmpty then
      throw new IllegalArgumentException("Invalid dataset_slug. Expected 'owner/dataset-name'.")

    val authHeaderOpt: Option[String] =
      if cfg.kaggleKey.startsWith("KGAT_") then Some(s"Bearer ${cfg.kaggleKey}")
      else if cfg.kaggleUsername.nonEmpty && cfg.kaggleKey.nonEmpty then
        val creds = Base64.getEncoder.encodeToString(
          s"${cfg.kaggleUsername}:${cfg.kaggleKey}".getBytes(StandardCharsets.UTF_8)
        )
        Some(s"Basic $creds")
      else None

    val authMode = if authHeaderOpt.isDefined then "authenticated" else "public"
    DemoLog.branch("KAGGLE", s"Requesting ${DemoLog.white(datasetSlug)} ${DemoLog.dim(s"($authMode mode)")}")

    val uri = URI.create(s"https://www.kaggle.com/api/v1/datasets/download/${parts(0)}/${parts(1)}")
    val reqBuilder = HttpRequest
      .newBuilder(uri)
      .timeout(Duration.ofMinutes(3))
      .GET()
    authHeaderOpt.foreach(h => reqBuilder.header("Authorization", h))
    val req = reqBuilder.build()

    val targetDir = cfg.rawDataDir.toAbsolutePath.normalize().resolve(sanitizeIdentifier(datasetSlug))
    Files.createDirectories(targetDir)
    val downloadPath = targetDir.resolve("dataset.download")

    // Follow 30x redirect manually WITHOUT Authorization header so GCS signed URLs succeed
    val (firstResp, authMs) = DemoLog.withSpinner(s"Calling Kaggle API for $datasetSlug...") {
      authHttpClient.send(req, HttpResponse.BodyHandlers.ofFile(downloadPath))
    }
    val finalStatus =
      if Set(301, 302, 303, 307, 308).contains(firstResp.statusCode()) then
        val location = firstResp
          .headers()
          .firstValue("Location")
          .orElseThrow(() => new RuntimeException("Kaggle redirect missing Location header."))
        DemoLog.subBranch(s"HTTP ${firstResp.statusCode()} redirect (${DemoLog.fmtMs(authMs)}) ${DemoLog.dim("→ signed storage URL (auth stripped)")}")
        Files.deleteIfExists(downloadPath)
        val signedReq = HttpRequest
          .newBuilder(URI.create(location))
          .timeout(Duration.ofMinutes(5))
          .GET()
          .build()
        val (dlResp, dlMs) = DemoLog.withSpinner("Downloading dataset archive from signed URL...") {
          downloadHttpClient.send(signedReq, HttpResponse.BodyHandlers.ofFile(downloadPath))
        }
        val sizeBytes = if Files.exists(downloadPath) then Files.size(downloadPath) else 0L
        DemoLog.subBranch(s"Downloaded ${DemoLog.white(DemoLog.fmtBytes(sizeBytes))} in ${DemoLog.white(DemoLog.fmtMs(dlMs))}")
        dlResp.statusCode()
      else
        DemoLog.subBranch(s"HTTP ${firstResp.statusCode()} in ${DemoLog.fmtMs(authMs)}")
        firstResp.statusCode()

    if finalStatus == 401 || finalStatus == 403 then
      Files.deleteIfExists(downloadPath)
      throw new IllegalArgumentException(
        s"Dataset '$datasetSlug' requires Kaggle credentials (HTTP $finalStatus). Fill KAGGLE_USERNAME and KAGGLE_KEY in .env."
      )
    if finalStatus >= 400 then
      Files.deleteIfExists(downloadPath)
      throw new RuntimeException(s"Kaggle API returned HTTP $finalStatus for dataset '$datasetSlug'.")

    val headerBytes = new Array[Byte](4)
    val bytesRead = Using.resource(new FileInputStream(downloadPath.toFile))(_.read(headerBytes))
    val isZip = bytesRead >= 2 && headerBytes(0) == 'P'.toByte && headerBytes(1) == 'K'.toByte

    if isZip then
      var extractedCount = 0
      Using.resource(new ZipInputStream(new FileInputStream(downloadPath.toFile))) { zis =>
        var entry = zis.getNextEntry
        while entry != null do
          val outPath = targetDir.resolve(entry.getName).normalize()
          if !outPath.startsWith(targetDir) then
            throw new SecurityException(s"Blocked unsafe zip entry: ${entry.getName}")
          if entry.isDirectory then Files.createDirectories(outPath)
          else
            Files.createDirectories(outPath.getParent)
            Files.copy(zis, outPath, StandardCopyOption.REPLACE_EXISTING)
            extractedCount += 1
          zis.closeEntry()
          entry = zis.getNextEntry
      }
      Files.deleteIfExists(downloadPath)
      DemoLog.subLeaf(s"Extracted ${DemoLog.white(extractedCount.toString)} file(s) ${DemoLog.dim("→")} ${DemoLog.dim(targetDir.toString)}")
    else
      val csvOut = targetDir.resolve(s"${sanitizeIdentifier(parts(1))}.csv")
      Files.move(downloadPath, csvOut, StandardCopyOption.REPLACE_EXISTING)
      DemoLog.subLeaf(s"Saved CSV ${DemoLog.dim("→")} ${DemoLog.dim(csvOut.toString)}")

    targetDir

  def loadCsvIntoRaw(csvPath: Path, datasetSlug: String, truncateBeforeLoad: Boolean): ujson.Obj =
    val rawFileName = csvPath.getFileName.toString
    val stem = rawFileName.stripSuffix(".csv").stripSuffix(".CSV")
    val tableName = sanitizeIdentifier(stem, prefix = "kaggle_")
    val qualified = s"raw.$tableName"

    val rawHeaders: Seq[String] = Using.resource(
      new BufferedReader(new InputStreamReader(Files.newInputStream(csvPath), StandardCharsets.UTF_8))
    ) { reader =>
      val firstLine = reader.readLine()
      if firstLine == null || firstLine.trim.isEmpty then Seq.empty
      else
        Using.resource(CSVParser.parse(firstLine, CSVFormat.DEFAULT)) { parser =>
          parser.getRecords.asScala.headOption.map(_.asScala.toSeq).getOrElse(Seq.empty)
        }
    }

    if rawHeaders.isEmpty then
      return ujson.Obj(
        "file_name" -> rawFileName,
        "target_table" -> qualified,
        "row_count" -> 0,
        "status" -> "skipped",
        "message" -> "Empty CSV file"
      )

    val cols = dedupeColumns(rawHeaders)
    val colDefsSql = (cols.map(c => s"${quoteIdent(c)} TEXT") :+
      "_ingested_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP").mkString(", ")
    val colListSql = cols.map(quoteIdent).mkString(", ")

    val fileSize = Files.size(csvPath)
    val copyStart = System.nanoTime()
    DemoLog.branch("KAGGLE", s"COPY ${DemoLog.white(rawFileName)} (${DemoLog.fmtBytes(fileSize)}, ${cols.size} cols) ${DemoLog.dim("→")} ${DemoLog.green(qualified)}")
    val rowCount = Database.withTransaction { conn =>
      Using.resource(conn.createStatement()) { stmt =>
        stmt.execute(s"CREATE TABLE IF NOT EXISTS raw.${quoteIdent(tableName)} ($colDefsSql)")
        if truncateBeforeLoad then
          stmt.execute(s"TRUNCATE TABLE raw.${quoteIdent(tableName)}")
      }

      val copySql =
        s"COPY raw.${quoteIdent(tableName)} ($colListSql) FROM STDIN WITH (FORMAT CSV, HEADER TRUE)"
      val copyMgr = conn.unwrap(classOf[PGConnection]).getCopyAPI
      try
        Using.resource(
          DemoLog.countingReader(
            new BufferedReader(new InputStreamReader(Files.newInputStream(csvPath), StandardCharsets.UTF_8)),
            fileSize,
            s"JDBC COPY $qualified"
          )
        ) { reader =>
          copyMgr.copyIn(copySql, reader)
        }
      finally DemoLog.finishProgress()

      Using.resource(conn.createStatement()) { stmt =>
        Using.resource(stmt.executeQuery(s"SELECT COUNT(*) FROM raw.${quoteIdent(tableName)}")) { rs =>
          if rs.next() then rs.getLong(1) else 0L
        }
      }
    }

    val copyMs = (System.nanoTime() - copyStart) / 1_000_000L
    recordAudit(datasetSlug, rawFileName, qualified, rowCount, "success", "Loaded via JDBC COPY")
    DemoLog.subLeaf(s"${DemoLog.green("✓")} Loaded ${DemoLog.white(DemoLog.fmtInt(rowCount))} rows in ${DemoLog.white(DemoLog.fmtMs(copyMs))} ${DemoLog.dim("· logged to raw.ingest_audit")}")
    ujson.Obj(
      "file_name" -> rawFileName,
      "target_table" -> qualified,
      "row_count" -> rowCount.toDouble,
      "status" -> "success"
    )

  def ingestDataset(
    datasetSlugOpt: Option[String],
    forceRefresh: Boolean,
    truncateBeforeLoad: Boolean
  ): ujson.Obj =
    val cfg = AppConfig.load
    val slug = normalizeSlug(datasetSlugOpt.map(_.trim).filter(_.nonEmpty).getOrElse(cfg.kaggleDataset.trim))
    if slug.isEmpty || !slug.contains("/") then
      throw new IllegalArgumentException("Invalid dataset_slug. Expected 'owner/dataset-name'.")

    if !forceRefresh && alreadyIngested(slug) then
      DemoLog.branch("SKIP", s"Dataset ${DemoLog.white(slug)} already in ${DemoLog.dim("raw.ingest_audit")} (pass force_refresh=true to re-ingest)")
      return ujson.Obj("dataset_slug" -> slug, "skipped" -> true, "files" -> ujson.Arr())

    val targetDir = downloadAndUnzip(slug, cfg)
    val csvFiles = Using.resource(Files.walk(targetDir)) { stream =>
      stream
        .iterator()
        .asScala
        .filter(p => Files.isRegularFile(p) && p.getFileName.toString.toLowerCase.endsWith(".csv"))
        .toSeq
        .sortBy(_.toString)
    }

    if csvFiles.isEmpty then
      throw new IllegalArgumentException(s"No CSV files found after downloading '$slug'.")

    val results = csvFiles.map { csvFile =>
      try loadCsvIntoRaw(csvFile, slug, truncateBeforeLoad)
      catch
        case e: Throwable =>
          recordAudit(slug, csvFile.getFileName.toString, s"raw.kaggle_${csvFile.getFileName}", 0L, "failed", e.getMessage)
          throw e
    }

    ujson.Obj(
      "dataset_slug" -> slug,
      "skipped" -> false,
      "files" -> ujson.Arr.from(results)
    )
