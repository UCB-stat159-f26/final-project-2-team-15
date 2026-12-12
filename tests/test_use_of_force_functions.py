import pandas as pd
import pytest

from scripts.use_of_force_functions import (
    clean_use_of_force_data,
    make_force_use_table,
    make_incident_table,
    make_subject_incident_table,
    summarize_force_levels_by_race,
    summarize_incidents_by_block,
)


def example_data():
    return pd.DataFrame({
        "Incident Number": [1, 1, 1, 2, 2, 3],
        "Subject_Incident Number": [10, 10, 11, 20, None, 30],
        "Use of Force Number": [100, 100, 101, 200, 200, 300],
        "OccurredDate": ["2024-01-01"] * 3 + ["2024-01-02"] * 2 + ["2024-01-03"],
        "City": ["Berkeley ", "Berkeley ", "Berkeley ", "Berkeley", "Berkeley", "Albany"],
        "Block Address": [" 100 Block A", " 100 Block A", " 100 Block A", "200 Block B", "200 Block B", "300 Block C"],
        "Race": ["Black", "Black", "White", "Asian", "Asian", "Black"],
        "Use of Force Level": ["Level 1 ", "Level 1 ", "Level 2", "Level 1", "Level 2", "Level 3"],
    })


def test_clean_strips_whitespace_without_dropping_rows():
    raw = example_data()
    cleaned = clean_use_of_force_data(raw)
    assert len(cleaned) == len(raw)
    assert cleaned.loc[0, "City"] == "Berkeley"
    assert cleaned.loc[0, "Use of Force Level"] == "Level 1"
    assert raw.loc[0, "City"] == "Berkeley "  # original was not mutated


def test_incident_table_has_one_row_per_incident():
    cleaned = clean_use_of_force_data(example_data())
    incidents = make_incident_table(cleaned)
    assert incidents["Incident Number"].nunique() == 3
    assert len(incidents) == 3


def test_incident_table_rejects_conflicting_descriptive_values():
    df = example_data()
    df.loc[1, "City"] = "Oakland"
    with pytest.raises(ValueError, match="Conflicting values"):
        make_incident_table(clean_use_of_force_data(df))


def test_subject_and_force_use_pairs_are_distinct():
    cleaned = clean_use_of_force_data(example_data())
    subjects = make_subject_incident_table(cleaned)
    force_uses = make_force_use_table(cleaned)
    assert len(subjects) == 4
    assert len(force_uses) == 4


def test_race_summary_counts_incident_level_cooccurrence():
    cleaned = clean_use_of_force_data(example_data())
    summary = summarize_force_levels_by_race(cleaned)
    black_level_1 = summary.query("Race == 'Black' and `Use of Force Level` == 'Level 1'")
    assert black_level_1.iloc[0]["incident_count"] == 1
    assert black_level_1.iloc[0]["race_incident_count"] == 2
    assert black_level_1.iloc[0]["percentage"] == 50


def test_block_summary_counts_distinct_berkeley_incidents():
    cleaned = clean_use_of_force_data(example_data())
    summary = summarize_incidents_by_block(cleaned)
    assert summary.iloc[0]["Block Address"] == "100 Block A"
    assert summary.iloc[0]["incident_count"] == 1
    assert "300 Block C" not in summary["Block Address"].tolist()
