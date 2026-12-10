import pandas as pd

# Helper function for cleaning the dataset; these are private functions
# Convert Data Types
def _convert_datatypes(df):
    """
    Convert identifier and datetime columns to appropriate data types. This function does not remove duplicates or missing records.

    Takes in a Crime dataset containing Case_Number, ZIP_Code, and Occurred_Datetime columns.

    Returns a copy of the DataFrame with string identifiers and timezone-aware occurrence timestamps in Berkeley local time.
    """
    df = df.copy()

    df["Case_Number"] = df["Case_Number"].astype("string")
    df["ZIP_Code"] = df["ZIP_Code"].astype("string")

    df["Occurred_Datetime"] = (
        pd.to_datetime(
            df["Occurred_Datetime"],
            utc=True,
            errors="raise"
        )
        .dt.tz_convert("America/Los_Angeles")
    )

    return df

# Handling Duplicates
def _handle_duplicates(df):
    """
    Reduce crime records to one observation per unique case.

    Take in a Crime dataset containing case identifiers and case-level information.

    Returning the same Dataset containing only one observation per case number, with the index reset.

    Raises a ValueError if case numbers are missing or records sharing a case number contain conflicting case-level information.
    """
    if df["Case_Number"].isna().any():
        raise ValueError("Missing case numbers.")

    relevant_columns = [
        "Occurred_Datetime",
        "Incident_Type",
        "Block_Address",
        "City",
        "ZIP_Code"
    ]

    case_consistency = (df.groupby("Case_Number")[relevant_columns].nunique(dropna=False))

    if case_consistency.gt(1).any(axis=1).any():
        raise ValueError("Conflicting records found within case numbers.")

    df = (df.drop_duplicates(subset="Case_Number").reset_index(drop=True))

    return df

# Clean Crime Data Public Function
def clean_crime_data(df):
    """
    Prepare raw Berkeley crime records for case-level analysis.

    The cleaning procedure selects relevant case-level columns, converts data types and timestamps, validates case consistency, and removes repeated case numbers.

    Takes in the raw Berkeley Crime Data containing the required columns. Returns a cleaned dataset with one observation per unique case number.

    Notes
    -----
    Statute-level information and individual record identifiers are excluded because the unit of analysis is the case.

    Missing occurrence timestamps and geographic information are preserved for question-specific handling.

    The input DataFrame is not modified.
    """
    relevant_columns = [
        "Case_Number",
        "Occurred_Datetime",
        "Incident_Type",
        "Block_Address",
        "City",
        "ZIP_Code"
    ]

    df = df[relevant_columns].copy()

    df = _convert_datatypes(df)
    df = _handle_duplicates(df)

    return df

# Add Columns for Temporal Analysis
def add_temporal_features(df):
    """
    Generate temporal features from occurrence timestamps.

    Takes in a cleaned crime dataset where the Occurred_Datetime column is in Berkeley local time.

    Returns a copy of the dataset with Year, Month, Hour, Day_of_Week, Day_of_Week_Num, and Is_Weekend columns. Monday is represented by 0 and Sunday by 6.
    """
    df = df.copy()

    datetime = df["Occurred_Datetime"]

    df["Year"] = datetime.dt.year.astype("Int64")
    df["Month"] = datetime.dt.month.astype("Int64")
    df["Hour"] = datetime.dt.hour.astype("Int64")

    df["Day_of_Week"] = datetime.dt.day_name()
    df["Day_of_Week_Num"] = datetime.dt.day_of_week.astype("Int64")

    df["Is_Weekend"] = df["Day_of_Week_Num"].ge(5)

    return df

# Calculate Temporal Distribution
def calculate_temporal_distribution(df, time_column, normalize=False):
    """
    Calculate temporal distributions by incident type.

    Takes in the crime dataset containing Incident_Type and temporal feature columns, and a Temporal column used for grouping. Additionally, it has a normalize indicator. If True, it returns proportions within each incident type. Otherwise, return incident counts.

    Overall, it returns a pivot table with incident types as rows and temporal categories as columns.
    """
    distribution = (
        df.groupby(["Incident_Type", time_column])
        .size()
        .unstack(fill_value=0)
    )

    if normalize:
        distribution = distribution.div(
            distribution.sum(axis=1),
            axis=0
        )

    return distribution

# Similarly, Calculate Spatial Distribution
def calculate_spatial_distribution(df, spatial_column="ZIP_Code", normalize=False):
    """
	Same feature as the temporal distribution, but for spatial columns here in this function.
    """
    distribution = (
        df.groupby([spatial_column, "Incident_Type"])
        .size()
        .unstack(fill_value=0)
    )

    if normalize:
        distribution = distribution.div(
            distribution.sum(axis=1),
            axis=0
        )

    return distribution