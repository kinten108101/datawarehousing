# Da Lat OTA Campaign DSS — Scala 3 Backend & Data Warehouse

Xem hướng dẫn chi tiết đầy đủ (cấu hình `.env`, API endpoints, TiDB Cloud, Kaggle ingest và kiểm tra DB) tại [`BACKEND_GUIDE.md`](BACKEND_GUIDE.md).

## 1. Setup Environment Variables

Copy `.env.example` to `.env` and fill in your TiDB Cloud (PostgreSQL-compatible) and Kaggle credentials:

```sh
cp .env.example .env
```

> Never commit `.env` to Git.

## 2. Run Scala Backend with Docker Compose

```sh
docker compose up --build backend
```

## 3. Run Scala Backend with sbt (Local)

```sh
sbt compile
sbt test
sbt run
```

Server listens on `http://localhost:8000` (health check: `GET /health`).
