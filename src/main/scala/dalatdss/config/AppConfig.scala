package dalatdss.config

import java.nio.charset.StandardCharsets
import java.nio.file.{Files, Path, Paths}
import scala.jdk.CollectionConverters.*

final case class AppConfig(
  dbHost: String,
  dbPort: Int,
  dbName: String,
  dbUser: String,
  dbPassword: String,
  dbSslMode: String,
  dbSslRootCert: String,
  apiHost: String,
  apiPort: Int,
  kaggleUsername: String,
  kaggleKey: String,
  kaggleDataset: String,
  rawDataDir: Path
):
  def jdbcUrl: String =
    s"jdbc:postgresql://$dbHost:$dbPort/$dbName"

object AppConfig:
  private lazy val dotEnv: Map[String, String] = loadDotEnv(Paths.get(".env"))

  private def loadDotEnv(path: Path): Map[String, String] =
    if !Files.exists(path) then Map.empty
    else
      Files
        .readAllLines(path, StandardCharsets.UTF_8)
        .asScala
        .map(_.trim)
        .filter(line => line.nonEmpty && !line.startsWith("#") && line.contains("="))
        .flatMap { line =>
          val idx = line.indexOf('=')
          val key = line.substring(0, idx).trim
          val rawVal = line.substring(idx + 1).trim
          val unquoted =
            if (rawVal.startsWith("\"") && rawVal.endsWith("\"")) ||
              (rawVal.startsWith("'") && rawVal.endsWith("'"))
            then rawVal.substring(1, rawVal.length - 1)
            else rawVal
          if key.nonEmpty then Some(key -> unquoted) else None
        }
        .toMap

  private def get(key: String, default: String): String =
    sys.env.get(key).filter(_.nonEmpty).orElse(dotEnv.get(key).filter(_.nonEmpty)).getOrElse(default)

  lazy val load: AppConfig = AppConfig(
    dbHost = get("DB_HOST", "localhost"),
    dbPort = get("DB_PORT", "5432").toIntOption.getOrElse(5432),
    dbName = get("DB_NAME", "postgres"),
    dbUser = get("DB_USER", "postgres"),
    dbPassword = get("DB_PASSWORD", ""),
    dbSslMode = get("DB_SSLMODE", "prefer"),
    dbSslRootCert = get("DB_SSLROOTCERT", ""),
    apiHost = get("API_HOST", "0.0.0.0"),
    apiPort = get("API_PORT", "8000").toIntOption.getOrElse(8000),
    kaggleUsername = get("KAGGLE_USERNAME", ""),
    kaggleKey = get("KAGGLE_KEY", ""),
    kaggleDataset = get("KAGGLE_DATASET", ""),
    rawDataDir = Paths.get(get("RAW_DATA_DIR", "./data/raw"))
  )
