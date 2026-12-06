"""Row fingerprints for snapshot-based incremental extraction."""

from __future__ import annotations

import hashlib
import os
import uuid
from functools import reduce

import pandas as pd
from sqlalchemy import text

from utils.sqlserver import get_engine


STATE_COLUMNS = ["source_name", "row_key_hash", "row_hash"]
LOOKUP_BATCH_SIZE = 2_000
FULL_LOAD_SOURCES = {
    "building_full_load": "building_metadata",
    "train_full_load": "train",
    "weather_full_load": "weather",
}


def _canonical_value(value) -> str:
    if pd.isna(value):
        return "<NULL>"
    if isinstance(value, pd.Timestamp):
        return value.strftime("%Y-%m-%dT%H:%M:%S.%f")
    if isinstance(value, float):
        return format(value, ".15g")
    return str(value)


def _hash_columns(df: pd.DataFrame, columns: list[str]) -> pd.Series:
    values = [df[column].map(_canonical_value) for column in columns]
    serialized = reduce(lambda left, right: left + "\x1f" + right, values)
    return serialized.map(lambda value: hashlib.sha256(value.encode("utf-8")).hexdigest())


def fingerprint_rows(df, source_name, key_columns, row_columns) -> pd.DataFrame:
    """Produce stable SHA-256 fingerprints for an input source chunk."""
    missing = sorted((set(key_columns) | set(row_columns)) - set(df.columns))
    if missing:
        raise ValueError(f"Thiếu cột để tạo fingerprint: {missing}")
    return pd.DataFrame(
        {
            "source_name": source_name,
            "row_key_hash": _hash_columns(df, key_columns),
            "row_hash": _hash_columns(df, row_columns),
        },
        index=df.index,
    )


def _known_hashes(source_name: str, key_hashes: pd.Series) -> dict[str, str]:
    """Query state in parameter-safe batches without holding all source state in memory."""
    known: dict[str, str] = {}
    unique_keys = key_hashes.drop_duplicates().tolist()
    with get_engine().connect() as conn:
        for start in range(0, len(unique_keys), LOOKUP_BATCH_SIZE):
            batch = unique_keys[start : start + LOOKUP_BATCH_SIZE]
            placeholders = ", ".join(f":key_{i}" for i in range(len(batch)))
            params = {"source_name": source_name}
            params.update({f"key_{i}": value for i, value in enumerate(batch)})
            rows = conn.execute(
                text(
                    f"SELECT row_key_hash, row_hash FROM control.source_row_state "
                    f"WHERE source_name = :source_name "
                    f"AND row_key_hash IN ({placeholders})"
                ),
                params,
            )
            known.update({row.row_key_hash: row.row_hash for row in rows})
    return known


def select_new_or_changed(df, source_name, key_columns, row_columns):
    """Keep only rows missing from, or different to, the last committed snapshot."""
    state = fingerprint_rows(df, source_name, key_columns, row_columns)
    # ``DataFrame.apply(..., axis=1)`` returns an empty *DataFrame* (rather
    # than an empty Series) for an empty input on some pandas versions.  That
    # can subsequently make ``df.loc[changed]`` lose its schema.  An empty
    # delta is valid for an incremental run, so preserve the original columns.
    if df.empty:
        return df.copy(), state.loc[:, STATE_COLUMNS].reset_index(drop=True)
    known = _known_hashes(source_name, state["row_key_hash"])
    changed = state.apply(
        lambda row: known.get(row["row_key_hash"]) != row["row_hash"], axis=1
    )
    return df.loc[changed].copy(), state.loc[changed, STATE_COLUMNS].reset_index(drop=True)


def write_state_file(state, output_dir, prefix, sequence) -> str:
    os.makedirs(output_dir, exist_ok=True)
    path = os.path.join(output_dir, f"{prefix}_state_{sequence:05d}.csv")
    state.loc[:, STATE_COLUMNS].to_csv(path, index=False)
    return path


def _merge_state_frame(conn, state) -> None:
    if state.empty:
        return
    temp_table = f"source_state_{uuid.uuid4().hex[:16]}"
    try:
        state.loc[:, STATE_COLUMNS].to_sql(
            name=temp_table,
            schema="control",
            con=conn,
            if_exists="fail",
            index=False,
            chunksize=1_000,
        )
        conn.execute(
            text(
                f"""
                MERGE control.source_row_state AS target
                USING control.[{temp_table}] AS source
                  ON target.source_name = source.source_name
                 AND target.row_key_hash = source.row_key_hash
                WHEN MATCHED AND target.row_hash <> source.row_hash THEN
                    UPDATE SET row_hash = source.row_hash,
                               last_seen_at = SYSUTCDATETIME()
                WHEN NOT MATCHED BY TARGET THEN
                    INSERT (source_name, row_key_hash, row_hash, first_seen_at, last_seen_at)
                    VALUES (source.source_name, source.row_key_hash, source.row_hash,
                            SYSUTCDATETIME(), SYSUTCDATETIME());
                """
            )
        )
    finally:
        conn.execute(text(f"DROP TABLE IF EXISTS control.[{temp_table}]"))


def persist_source_state(conn, payload) -> None:
    """Persist source state only after staging has loaded successfully."""
    context = payload["context"]
    state = payload.get("source_state")
    state_files = payload.get("state_files")
    if context["load_type"] == "full":
        source_name = FULL_LOAD_SOURCES[context["pipeline_name"]]
        if not isinstance(state, pd.DataFrame) and state_files is None:
            raise ValueError(f"Full load {source_name} thiếu trạng thái hash")
        # A full load replaces the stage table, including when the source is
        # empty. Clear only this source's prior fingerprints in the same
        # transaction that writes the new state and marks the run successful.
        conn.execute(
            text("DELETE FROM control.source_row_state WHERE source_name = :source_name"),
            {"source_name": source_name},
        )
    if isinstance(state, pd.DataFrame):
        _merge_state_frame(conn, state)
    for path in state_files or []:
        for state_chunk in pd.read_csv(path, chunksize=50_000):
            _merge_state_frame(conn, state_chunk)
