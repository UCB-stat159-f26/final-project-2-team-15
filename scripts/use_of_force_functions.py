"""Reusable cleaning and summary functions for the BPD use-of-force dataset.

The functions intentionally do not remove duplicate raw rows automatically.
They use distinct identifiers appropriate to each unit of analysis.
"""

from pathlib import Path
from typing import Union

import pandas as pd

DataSource = Union[str, Path, pd.DataFrame]

INCIDENT_COL = "Incident Number"
SUBJECT_COL = "Subject_Incident Number"
FORCE_USE_COL = "Use of Force Number"
DATE_COL = "OccurredDate"
CITY_COL = "City"
BLOCK_COL = "Block Address"
RACE_COL = "Race"
LEVEL_COL = "Use of Force Level"


def clean_use_of_force_data(source: DataSource) -> pd.DataFrame:
    """Load the CSV (or copy a DataFrame) and strip surrounding text whitespace.

    This function does not drop rows, impute missing values, or alter the raw file.
    """
    if isinstance(source, pd.DataFrame):
        df = source.copy()
    else:
        df = pd.read_csv(source)

    for column in df.select_dtypes(include=["object", "string"]).columns:
        df[column] = df[column].map(
            lambda value: value.strip() if isinstance(value, str) else value
        )
    return df


def _require_columns(df: pd.DataFrame, columns: list[str]) -> None:
    """Validate that the DataFrame contains all required columns.

    Raises a ValueError if any required columns are missing,
    preventing downstream errors during data processing.
    """
    missing = [column for column in columns if column not in df.columns]
    if missing:
        raise ValueError(f"Missing required column(s): {missing}")


def _check_constant_values(
    df: pd.DataFrame, group_col: str, value_cols: list[str]
) -> None:
    """Raise if a group has conflicting nonmissing values in a descriptive field."""
    for column in value_cols:
        conflicts = df.groupby(group_col, dropna=True)[column].nunique(dropna=True)
        conflicts = conflicts[conflicts > 1]
        if not conflicts.empty:
            examples = conflicts.index.tolist()[:5]
            raise ValueError(
                f"Conflicting values for {column!r} within {group_col!r}; "
                f"example group(s): {examples}"
            )


def make_incident_table(df: pd.DataFrame) -> pd.DataFrame:
    """Return one row per nonmissing incident ID.

    Date, city, and block are included when available. If the source has conflicting
    nonmissing values for one incident, raise an error rather than silently choosing.
    Missing descriptive values are allowed.
    """
    _require_columns(df, [INCIDENT_COL])
    descriptive_cols = [
        column for column in [DATE_COL, CITY_COL, BLOCK_COL] if column in df.columns
    ]
    usable = df.loc[df[INCIDENT_COL].notna(), [INCIDENT_COL, *descriptive_cols]].copy()
    _check_constant_values(usable, INCIDENT_COL, descriptive_cols)
    if not descriptive_cols:
        return usable[[INCIDENT_COL]].drop_duplicates().reset_index(drop=True)
    return (
        usable.groupby(INCIDENT_COL, as_index=False, sort=False)[descriptive_cols]
        .first()
        .reset_index(drop=True)
    )


def make_subject_incident_table(df: pd.DataFrame) -> pd.DataFrame:
    """Return distinct incident–subject ID pairs where both IDs are present."""
    _require_columns(df, [INCIDENT_COL, SUBJECT_COL])
    return (
        df.loc[df[INCIDENT_COL].notna() & df[SUBJECT_COL].notna(),
               [INCIDENT_COL, SUBJECT_COL]]
        .drop_duplicates()
        .reset_index(drop=True)
    )


def make_force_use_table(df: pd.DataFrame) -> pd.DataFrame:
    """Return distinct incident–use-of-force ID pairs where both IDs are present."""
    _require_columns(df, [INCIDENT_COL, FORCE_USE_COL])
    return (
        df.loc[df[INCIDENT_COL].notna() & df[FORCE_USE_COL].notna(),
               [INCIDENT_COL, FORCE_USE_COL]]
        .drop_duplicates()
        .reset_index(drop=True)
    )


def summarize_force_levels_by_race(df: pd.DataFrame) -> pd.DataFrame:
    """Summarize incident-level co-occurrence of reported race and force level.

    Each incident is counted once per race/level combination. An incident may include
    multiple reported races and multiple recorded force levels, so percentages across
    force levels can sum to more than 100%. This is not an individual-level risk rate.
    """
    _require_columns(df, [INCIDENT_COL, RACE_COL, LEVEL_COL])

    race_incidents = df[[INCIDENT_COL, RACE_COL]].dropna().drop_duplicates()
    level_incidents = df[[INCIDENT_COL, LEVEL_COL]].dropna().drop_duplicates()
    race_incidents = race_incidents.loc[race_incidents[RACE_COL].astype(str).str.strip() != ""]
    level_incidents = level_incidents.loc[level_incidents[LEVEL_COL].astype(str).str.strip() != ""]

    paired = race_incidents.merge(level_incidents, on=INCIDENT_COL, how="inner")
    if paired.empty:
        return pd.DataFrame(
            columns=[RACE_COL, LEVEL_COL, "incident_count", "race_incident_count", "percentage"]
        )

    counts = (
        paired.groupby([RACE_COL, LEVEL_COL], as_index=False)[INCIDENT_COL]
        .nunique()
        .rename(columns={INCIDENT_COL: "incident_count"})
    )
    denominators = (
        paired.groupby(RACE_COL)[INCIDENT_COL]
        .nunique()
        .rename("race_incident_count")
        .reset_index()
    )
    summary = counts.merge(denominators, on=RACE_COL, how="left")
    summary["percentage"] = (
        100 * summary["incident_count"] / summary["race_incident_count"]
    )
    return summary.sort_values([RACE_COL, LEVEL_COL]).reset_index(drop=True)


def summarize_incidents_by_block(df: pd.DataFrame) -> pd.DataFrame:
    """Count distinct Berkeley incidents per nonmissing block address."""
    _require_columns(df, [INCIDENT_COL, CITY_COL, BLOCK_COL])
    incidents = make_incident_table(df)
    berkeley = incidents.loc[
        incidents[CITY_COL].fillna("").astype(str).str.strip().str.casefold() == "berkeley"
    ]
    berkeley = berkeley.loc[berkeley[BLOCK_COL].notna()].copy()
    berkeley = berkeley.loc[berkeley[BLOCK_COL].astype(str).str.strip() != ""]

    return (
        berkeley.groupby(BLOCK_COL, as_index=False)[INCIDENT_COL]
        .nunique()
        .rename(columns={INCIDENT_COL: "incident_count"})
        .sort_values("incident_count", ascending=False)
        .reset_index(drop=True)
    )
