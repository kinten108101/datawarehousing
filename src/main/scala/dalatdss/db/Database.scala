package dalatdss.db

import com.zaxxer.hikari.{HikariConfig, HikariDataSource}
import dalatdss.config.AppConfig

import java.nio.charset.StandardCharsets
import java.nio.file.{Files, Path, Paths}
import java.sql.Connection
import java.util.Properties
import scala.util.Using

object Database:
  private val cfg = AppConfig.load

  private lazy val dataSource: HikariDataSource =
    val hc = new HikariConfig()
    hc.setJdbcUrl(cfg.jdbcUrl)
    hc.setUsername(cfg.dbUser)
    hc.setPassword(cfg.dbPassword)
    hc.setDriverClassName("org.postgresql.Driver")
    hc.setMinimumIdle(1)
    hc.setMaximumPoolSize(5)
    // Keep lifetime & idle below TiDB Cloud Starter's ~340s public endpoint idle timeout
    hc.setIdleTimeout(180_000L)
    hc.setMaxLifetime(240_000L)
    hc.setKeepaliveTime(60_000L)
    hc.setConnectionTimeout(20_000L)
    hc.setConnectionTestQuery("SELECT 1")

    val props = new Properties()
    props.setProperty("sslmode", cfg.dbSslMode)
    if cfg.dbSslRootCert.nonEmpty then
      props.setProperty("sslrootcert", cfg.dbSslRootCert)
    else if cfg.dbSslMode == "verify-full" || cfg.dbSslMode == "verify-ca" then
      props.setProperty("sslfactory", "org.postgresql.ssl.DefaultJavaSSLFactory")
    hc.setDataSourceProperties(props)

    new HikariDataSource(hc)

  def withConnection[A](fn: Connection => A): A =
    Using.resource(dataSource.getConnection)(fn)

  def withTransaction[A](fn: Connection => A): A =
    withConnection { conn =>
      val prevAuto = conn.getAutoCommit
      conn.setAutoCommit(false)
      try
        val result = fn(conn)
        conn.commit()
        result
      catch
        case e: Throwable =>
          try conn.rollback()
          catch case _: Throwable => ()
          throw e
      finally
        try conn.setAutoCommit(prevAuto)
        catch case _: Throwable => ()
    }

  def close(): Unit =
    dataSource.close()

  private def resolveSqlDir(): Path =
    val candidates = Seq(
      Paths.get("sql"),
      Paths.get("/app/sql"),
      Paths.get("/sql")
    )
    candidates.find(Files.isDirectory(_)).getOrElse(Paths.get("sql"))

  def runSqlFile(filename: String): Unit =
    val file = resolveSqlDir().resolve(filename)
    val sqlText = Files.readString(file, StandardCharsets.UTF_8)
    withConnection { conn =>
      Using.resource(conn.createStatement()) { stmt =>
        stmt.execute(sqlText)
      }
    }

  def initDatabase(seed: Boolean = true): Seq[(String, String)] =
    runSqlFile("01_init_dw.sql")
    val seedFile = resolveSqlDir().resolve("02_seed_reference.sql")
    if seed && Files.exists(seedFile) then runSqlFile("02_seed_reference.sql")

    withConnection { conn =>
      Using.resource(
        conn.prepareStatement(
          """SELECT table_schema, table_name
            |FROM information_schema.tables
            |WHERE table_schema IN ('raw', 'dw')
            |ORDER BY table_schema, table_name""".stripMargin
        )
      ) { ps =>
        Using.resource(ps.executeQuery()) { rs =>
          val buf = scala.collection.mutable.ArrayBuffer.empty[(String, String)]
          while rs.next() do
            buf += ((rs.getString("table_schema"), rs.getString("table_name")))
          buf.toSeq
        }
      }
    }
