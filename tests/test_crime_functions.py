import pandas as pd
import pytest

from scripts.crime_functions import clean_crime_data, add_temporal_features

# Sample Dataset that will be used across all tests
@pytest.fixture
def sample_crime_data():
    return pd.DataFrame({
        "Case_Number": ["A001", "A001", "A002", "A003"],
        "Occurred_Datetime": [
            "2025/05/11 06:00:00+00",
            "2025/05/11 06:00:00+00",
            "2025/05/12 18:00:00+00",
            None
        ],
        "Incident_Type": [
            "Theft", "Theft", "Burglary", "Disturbance"
        ],
        "Block_Address": [
            "2100 CENTER ST",
            "2100 CENTER ST",
            "2000 CENTER ST",
            None
        ],
        "City": ["BERKELEY"] * 4,
        "ZIP_Code": [94704, 94704, 94703, 94702],
        "Statute": ["A", "B", "C", "D"]
    })

def test_clean_crime_data(sample_crime_data):
    result = clean_crime_data(sample_crime_data)

    # One observation per case
    assert len(result) == 3
    assert result["Case_Number"].is_unique

    # Irrelevant columns are removed
    assert "Statute" not in result.columns
    assert result.shape[1] == 6

    # Identifier data types
    assert str(result["Case_Number"].dtype) == "string"
    assert str(result["ZIP_Code"].dtype) == "string"

    # Timezone conversion
    assert str(result["Occurred_Datetime"].dt.tz) == "America/Los_Angeles"

    assert result.loc[0, "Occurred_Datetime"] == pd.Timestamp("2025-05-10 23:00:00", tz="America/Los_Angeles")

    # Missing values are preserved
    assert result["Occurred_Datetime"].isna().sum() == 1
    assert result["Block_Address"].isna().sum() == 1

    # Original DataFrame remains unchanged
    assert len(sample_crime_data) == 4
    assert "Statute" in sample_crime_data.columns

def test_add_temporal_features(sample_crime_data):
    cleaned = clean_crime_data(sample_crime_data)
    result = add_temporal_features(cleaned)

    # No observations are removed
    assert len(result) == len(cleaned)

    # Saturday observation
    assert result.loc[0, "Year"] == 2025
    assert result.loc[0, "Month"] == 5
    assert result.loc[0, "Hour"] == 23
    assert result.loc[0, "Day_of_Week"] == "Saturday"
    assert result.loc[0, "Day_of_Week_Num"] == 5
    assert result.loc[0, "Is_Weekend"]

    # Monday observation
    assert result.loc[1, "Hour"] == 11
    assert result.loc[1, "Day_of_Week"] == "Monday"
    assert result.loc[1, "Day_of_Week_Num"] == 0
    assert not result.loc[1, "Is_Weekend"]

    # Missing timestamps produce missing features
    assert pd.isna(result.loc[2, "Hour"])
    assert pd.isna(result.loc[2, "Day_of_Week"])
    assert pd.isna(result.loc[2, "Is_Weekend"])

    # Original DataFrame remains unchanged
    assert "Hour" not in cleaned.columns