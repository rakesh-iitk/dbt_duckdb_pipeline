# Automated Job Postings Pipeline (v1) - dbt + DuckDB

[![dbt build & publish](https://github.com/rakesh-iitk/dbt_duckdb_pipeline/actions/workflows/dbt_build.yml/badge.svg)](https://github.com/rakesh-iitk/dbt_duckdb_pipeline/actions/workflows/dbt_build.yml)
[![dbt Docs](https://img.shields.io/badge/dbt_docs-live-blue)](https://rakesh-iitk.github.io/dbt_duckdb_pipeline/)

![dbt pipeline diagram](img/dbt-pipeline.png)

A public dbt + DuckDB pipeline over real job postings, rebuilt and republished automatically on every push.

- Models the raw postings into tested, documented insight marts
- Publishes the docs site and the finished warehouse — open to anyone, no credentials
- Runs itself on GitHub Actions: every push and every Monday

> **v1 of this pipeline** — everything free and local-friendly: DuckDB as the warehouse, GitHub Actions as the scheduler.

| What I Built | How I Implemented | Where to Look |
| --- | --- | --- |
| **dbt pipeline** | sources → cleaned model → insight marts | [`analytics/models/`](analytics/models/) |
| **Documentation** | model and column descriptions, persisted to DuckDB | [`model_properties.yml`](analytics/models/model_properties.yml) |
| **Hosted dbt docs** | lineage, descriptions, column tests | [Live docs site](https://rakesh-iitk.github.io/dbt_duckdb_pipeline/) |
| **Public CI** | build + test + publish on every push | [Actions workflow](https://github.com/rakesh-iitk/dbt_duckdb_pipeline/actions/workflows/dbt_build.yml) |
| **Environments** | local `dev` vs CI `prod` schemas | [`ci/profiles.yml`](ci/profiles.yml) |
| **Published warehouse** | one `ATTACH`, queryable by anyone | [Query it](#-query-the-published-warehouse) |

---

## ⚙️ The dbt Pipeline

Raw postings flow through three dbt layers — declared sources → cleaned staging view → insight marts. The DAG below is the whole flow:

![dbt dag diagram](img/dag_pipeline.png)

| Model | Layer | Materialization | What it answers |
| --- | --- | --- | --- |
| `job_postings` | staging | view | Cleaned postings (rows with scrape errors removed) |
| `jobs_per_month` | mart | table | Postings per month per role |
| `top_locations` | mart | table | Postings per location |
| `monthly_summary` | mart | table | Monthly totals and share of remote postings |

And the dbt features doing the work:

| dbt Feature | How I Used It |
| --- | --- |
| Declared sources (no hardcoded paths in SQL) | [`source_properties.yml`](analytics/models/source_properties.yml) + `source('raw', 'job_postings')` |
| Model dependencies | `ref()` everywhere downstream; dbt resolves order and parallelism |
| Materializations | staging as `view`, marts as `table` |
| Docs | descriptions in [`model_properties.yml`](analytics/models/model_properties.yml), `persist_docs` writes them to DuckDB |
| Environments | local `dev` vs CI `prod` targets ([`ci/profiles.yml`](ci/profiles.yml)) |

`dbt build` compiles SQL, materializes models, and fails the run if any test fails — same command locally and in CI.

---

## 🚀 Production

GitHub Actions runs the whole pipeline — no laptop required: [`.github/workflows/dbt_build.yml`](.github/workflows/dbt_build.yml)

| Trigger | What happens |
| --- | --- |
| Push to `main` | Full rebuild |
| Weekly (Monday) | Scheduled rebuild — pipeline stays fresh |
| Manual (`workflow_dispatch`) | Run button in the Actions UI |

On each run, Actions:

1. Installs deps with `uv`
2. Downloads raw parquet
3. Runs `dbt build` with the committed CI profile (`prod` schema)
4. Publishes `catalog.duckdb` as a GitHub Release asset

The badge at the top of this README links to the latest runs.

---

## 🦆 Query the published warehouse

No clone required. [Install DuckDB](https://duckdb.org/docs/installation/) (`brew install duckdb`), then from a `duckdb` session:

```sql
INSTALL httpfs;
LOAD httpfs;

ATTACH 'https://github.com/rakesh-iitk/dbt_duckdb_pipeline/releases/download/warehouse/catalog.duckdb' AS jobs;
USE jobs.prod;
SHOW TABLES;

SELECT * FROM top_locations;
SELECT * FROM monthly_summary;
```

The attached database is read-only.

---

## 📖 Docs

Docs are generated with `dbt docs generate` and published to GitHub Pages:

**→ [rakesh-iitk.github.io/dbt_duckdb_pipeline](https://rakesh-iitk.github.io/dbt_duckdb_pipeline/)**

The site shows:

- The full **lineage graph** (sources → models → marts)
- **Model and column descriptions** from the YAML
- Which columns carry **tests**

---

## 💻 Run it yourself

```bash
uv sync
uv run python scripts/download_data.py
cd analytics && uv run dbt build
```

Optional docs locally:

```bash
uv run dbt docs generate
uv run dbt docs serve
```

---

## 📁 Project layout

```text
.
├── .github/workflows/dbt_build.yml   # public CI: build, test, publish
├── ci/profiles.yml                   # prod DuckDB target for Actions
├── data/                             # raw + warehouses (gitignored; CI regenerates)
├── docs/                             # dbt docs site (GitHub Pages)
├── img/                              # README images
├── analytics/
│   ├── dbt_project.yml
│   └── models/                       # SQL models, source_properties.yml, model_properties.yml
└── scripts/download_data.py          # fetch raw parquet before build
```
