"""
Export the MySQL mart_visitor_features table to Parquet files.

Run this script from the project root:

    python src/export_features.py
"""

from __future__ import annotations

import json
import os
import shutil
import sys
import time
from datetime import datetime, timezone
from pathlib import Path
from urllib.parse import quote_plus

import pandas as pd
from dotenv import load_dotenv
from sqlalchemy import create_engine, text
from sqlalchemy.engine import Engine
from sqlalchemy.exc import SQLAlchemyError


# ---------------------------------------------------------------------
# Project paths
# ---------------------------------------------------------------------

PROJECT_ROOT = Path(__file__).resolve().parents[1]

OUTPUT_DIR = (
    PROJECT_ROOT
    / "data"
    / "processed"
    / "visitor_features"
)

MANIFEST_FILE = OUTPUT_DIR / "export_manifest.json"


# ---------------------------------------------------------------------
# Export settings
# ---------------------------------------------------------------------

SOURCE_TABLE = "mart_visitor_features"
ORDER_COLUMN = "visitor_id"

CHUNK_SIZE = 50_000

# Start with 10,000 for the first test.
# Later change this to 100_000, then None for the complete export.
ROW_LIMIT: int | None = None

PARQUET_COMPRESSION = "snappy"


def load_database_config() -> dict[str, str]:
    """Load MySQL credentials from the project-level .env file."""

    env_path = PROJECT_ROOT / ".env"

    if not env_path.exists():
        raise FileNotFoundError(
            f"The .env file was not found at:\n{env_path}"
        )

    load_dotenv(env_path)

    config = {
        "user": os.getenv("MYSQL_USER", ""),
        "password": os.getenv("MYSQL_PASSWORD", ""),
        "host": os.getenv("MYSQL_HOST", "127.0.0.1"),
        "port": os.getenv("MYSQL_PORT", "3306"),
        "database": os.getenv("MYSQL_DATABASE", ""),
    }

    required_fields = ["user", "host", "port", "database"]

    missing_fields = [
        field
        for field in required_fields
        if not config[field]
    ]

    if missing_fields:
        raise ValueError(
            "Missing database settings: "
            + ", ".join(missing_fields)
        )

    return config


def create_mysql_engine(config: dict[str, str]) -> Engine:
    """Create the SQLAlchemy MySQL connection engine."""

    user = quote_plus(config["user"])
    password = quote_plus(config["password"])
    host = config["host"]
    port = config["port"]
    database = config["database"]

    connection_url = (
        f"mysql+pymysql://{user}:{password}"
        f"@{host}:{port}/{database}"
        "?charset=utf8mb4"
    )

    return create_engine(
        connection_url,
        pool_pre_ping=True,
        pool_recycle=1800,
        connect_args={
            "connect_timeout": 60,
            "read_timeout": 1800,
            "write_timeout": 1800,
        },
    )


def test_connection(engine: Engine) -> None:
    """Test the connection and print basic server information."""

    query = text(
        """
        SELECT
            DATABASE() AS database_name,
            VERSION() AS mysql_version,
            NOW() AS server_time
        """
    )

    with engine.connect() as connection:
        result = connection.execute(query).mappings().one()

    print("\nDatabase connection successful")
    print(f"Database:      {result['database_name']}")
    print(f"MySQL version: {result['mysql_version']}")
    print(f"Server time:   {result['server_time']}")


def get_exact_row_count(engine: Engine) -> int:
    """Get the exact number of records in the source table."""

    query = text(
        f"SELECT COUNT(*) FROM `{SOURCE_TABLE}`"
    )

    with engine.connect() as connection:
        count = connection.execute(query).scalar_one()

    return int(count)


def get_source_columns(engine: Engine) -> list[str]:
    """Retrieve source-table column names in their original order."""

    query = text(
        """
        SELECT COLUMN_NAME
        FROM INFORMATION_SCHEMA.COLUMNS
        WHERE TABLE_SCHEMA = DATABASE()
          AND TABLE_NAME = :table_name
        ORDER BY ORDINAL_POSITION
        """
    )

    with engine.connect() as connection:
        columns = connection.execute(
            query,
            {"table_name": SOURCE_TABLE},
        ).scalars().all()

    if not columns:
        raise RuntimeError(
            f"Table '{SOURCE_TABLE}' was not found."
        )

    return list(columns)


def prepare_output_directory() -> None:
    """Create the output directory and remove previous export parts."""

    OUTPUT_DIR.mkdir(
        parents=True,
        exist_ok=True,
    )

    for existing_file in OUTPUT_DIR.glob(
        "visitor_features_part_*.parquet"
    ):
        existing_file.unlink()

    if MANIFEST_FILE.exists():
        MANIFEST_FILE.unlink()


def check_disk_space() -> None:
    """Check and display available space on the destination drive."""

    disk_usage = shutil.disk_usage(OUTPUT_DIR)

    available_gb = disk_usage.free / (1024**3)
    total_gb = disk_usage.total / (1024**3)

    print(
        f"Disk space:    {available_gb:.2f} GB free "
        f"of {total_gb:.2f} GB"
    )

    if available_gb < 2:
        raise RuntimeError(
            "Less than 2 GB of disk space is available."
        )


def build_query() -> str:
    """Build the test or full export query."""

    query = f"""
        SELECT *
        FROM `{SOURCE_TABLE}`
        ORDER BY `{ORDER_COLUMN}`
    """

    if ROW_LIMIT is not None:
        query += f"\nLIMIT {int(ROW_LIMIT)}"

    return query


def export_table(
    engine: Engine,
    exact_source_rows: int,
    source_columns: list[str],
) -> dict:
    """Stream the source table and write each chunk to Parquet."""

    if ROW_LIMIT is None:
        expected_rows = exact_source_rows
        export_mode = "Full export"
    else:
        expected_rows = min(
            ROW_LIMIT,
            exact_source_rows,
        )
        export_mode = f"Test export: {expected_rows:,} rows"

    query = build_query()

    total_exported_rows = 0
    output_files: list[str] = []
    start_time = time.perf_counter()
    started_at = datetime.now(timezone.utc)

    print("\nStarting export")
    print(f"Source table:  {SOURCE_TABLE}")
    print(f"Export mode:   {export_mode}")
    print(f"Expected rows: {expected_rows:,}")
    print(f"Chunk size:    {CHUNK_SIZE:,}")
    print(f"Columns:       {len(source_columns)}")
    print("-" * 80)

    chunk_iterator = pd.read_sql_query(
        sql=query,
        con=engine,
        chunksize=CHUNK_SIZE,
    )

    part_number = 0

    for part_number, chunk in enumerate(
        chunk_iterator,
        start=1,
    ):
        if chunk.empty:
            continue

        if list(chunk.columns) != source_columns:
            raise RuntimeError(
                "Exported columns do not match the source metadata."
            )

        output_file = (
            OUTPUT_DIR
            / f"visitor_features_part_{part_number:04d}.parquet"
        )

        chunk.to_parquet(
            output_file,
            engine="pyarrow",
            compression=PARQUET_COMPRESSION,
            index=False,
        )

        chunk_rows = len(chunk)
        total_exported_rows += chunk_rows
        output_files.append(output_file.name)

        elapsed_seconds = time.perf_counter() - start_time

        rows_per_second = (
            total_exported_rows / elapsed_seconds
            if elapsed_seconds > 0
            else 0
        )

        progress_percentage = (
            total_exported_rows / expected_rows * 100
            if expected_rows > 0
            else 0
        )

        file_size_mb = (
            output_file.stat().st_size
            / (1024**2)
        )

        print(
            f"Part {part_number:04d} | "
            f"{chunk_rows:>7,} rows | "
            f"{total_exported_rows:>10,}/{expected_rows:,} | "
            f"{progress_percentage:6.2f}% | "
            f"{file_size_mb:7.2f} MB | "
            f"{rows_per_second:,.0f} rows/sec"
        )

    elapsed_seconds = time.perf_counter() - start_time
    finished_at = datetime.now(timezone.utc)

    if total_exported_rows != expected_rows:
        raise RuntimeError(
            "Row-count validation failed.\n"
            f"Expected: {expected_rows:,}\n"
            f"Exported: {total_exported_rows:,}"
        )

    total_output_bytes = sum(
        (OUTPUT_DIR / file_name).stat().st_size
        for file_name in output_files
    )

    manifest = {
        "source_table": SOURCE_TABLE,
        "source_database_rows": exact_source_rows,
        "row_limit": ROW_LIMIT,
        "exported_rows": total_exported_rows,
        "column_count": len(source_columns),
        "columns": source_columns,
        "chunk_size": CHUNK_SIZE,
        "part_count": part_number,
        "compression": PARQUET_COMPRESSION,
        "total_output_megabytes": round(
            total_output_bytes / (1024**2),
            2,
        ),
        "elapsed_seconds": round(
            elapsed_seconds,
            2,
        ),
        "started_at_utc": started_at.isoformat(),
        "finished_at_utc": finished_at.isoformat(),
        "output_files": output_files,
    }

    with MANIFEST_FILE.open(
        "w",
        encoding="utf-8",
    ) as file:
        json.dump(
            manifest,
            file,
            indent=2,
        )

    return manifest


def validate_parquet_export(manifest: dict) -> None:
    """Validate exported row counts using Parquet metadata."""

    import pyarrow.parquet as pq

    files = sorted(
        OUTPUT_DIR.glob(
            "visitor_features_part_*.parquet"
        )
    )

    if not files:
        raise RuntimeError(
            "No Parquet files were created."
        )

    parquet_row_count = 0

    for file in files:
        parquet_file = pq.ParquetFile(file)
        parquet_row_count += parquet_file.metadata.num_rows

    if parquet_row_count != manifest["exported_rows"]:
        raise RuntimeError(
            "Parquet validation failed.\n"
            f"Manifest rows: {manifest['exported_rows']:,}\n"
            f"Parquet rows:  {parquet_row_count:,}"
        )

    print("\nParquet validation successful")
    print(f"Files created: {len(files):,}")
    print(f"Rows stored:   {parquet_row_count:,}")
    print(
        f"Total size:    "
        f"{manifest['total_output_megabytes']:,.2f} MB"
    )


def main() -> None:
    """Execute the complete export process."""

    print("=" * 80)
    print("RETAILROCKET VISITOR FEATURE EXPORT")
    print("=" * 80)
    print(f"Project root:  {PROJECT_ROOT}")
    print(f"Output folder: {OUTPUT_DIR}")

    engine: Engine | None = None

    try:
        database_config = load_database_config()
        engine = create_mysql_engine(database_config)

        test_connection(engine)

        exact_source_rows = get_exact_row_count(engine)
        source_columns = get_source_columns(engine)

        print(
            f"\nExact source rows: {exact_source_rows:,}"
        )
        print(
            f"Source columns:    {len(source_columns):,}"
        )

        prepare_output_directory()
        check_disk_space()

        manifest = export_table(
            engine=engine,
            exact_source_rows=exact_source_rows,
            source_columns=source_columns,
        )

        validate_parquet_export(manifest)

        print("\n" + "=" * 80)
        print("EXPORT COMPLETED SUCCESSFULLY")
        print("=" * 80)
        print(
            f"Rows exported: {manifest['exported_rows']:,}"
        )
        print(
            f"Files created: {manifest['part_count']:,}"
        )
        print(
            f"Elapsed time:  "
            f"{manifest['elapsed_seconds'] / 60:.2f} minutes"
        )
        print(f"Manifest file: {MANIFEST_FILE}")

    except FileNotFoundError as error:
        print(f"\nConfiguration error:\n{error}")
        sys.exit(1)

    except ValueError as error:
        print(f"\nConfiguration error:\n{error}")
        sys.exit(1)

    except SQLAlchemyError as error:
        print("\nDatabase error:")
        print(error)
        print(
            "\nCheck that:\n"
            "1. MySQL Server is running.\n"
            "2. The .env username and password are correct.\n"
            "3. The database name is correct.\n"
            "4. MySQL is listening on port 3306."
        )
        sys.exit(1)

    except KeyboardInterrupt:
        print("\nExport interrupted by the user.")
        sys.exit(130)

    except Exception as error:
        print(f"\nUnexpected error:\n{error}")
        sys.exit(1)

    finally:
        if engine is not None:
            engine.dispose()


if __name__ == "__main__":
    main()