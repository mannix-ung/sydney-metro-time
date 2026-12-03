import pandas as pd
import glob
import sqlite3
import zipfile

# load all daily CSVs into the arrivals table
df = pd.concat([pd.read_csv(f) for f in glob.glob("data/daily/*.csv")], ignore_index=True)
con = sqlite3.connect("data/metro.db")
df["service_date"] = df["service_date"].astype("Int64")

time = df["arrival_time"].fillna(df["departure_time"])
time = pd.to_datetime(time, unit="s", utc=True).dt.tz_convert("Australia/Sydney")
df["hour"] = time.dt.hour.astype("Int64")


df.to_sql("arrivals", con=con, if_exists='replace', index=False)

with zipfile.ZipFile("data/timetables/timetable_20220405.zip") as z:
    stops = pd.read_csv(z.open("stops.txt"), dtype={"stop_id": str})


stops["stop_id"] = pd.to_numeric(stops["stop_id"], errors="coerce").astype("Int64")
stops["station"] = stops["stop_name"].str.replace(r" Station Platform \d+", "", regex=True)
stops = stops[stops["stop_name"].str.contains("Platform")]
stops[["stop_id", "stop_name", "station"]].to_sql("stops", con=con, if_exists='replace', index=False)

# Dates table
dates = pd.DataFrame({"date": pd.date_range("2022-04-01", "2022-06-30")})
dates["service_date"] = pd.to_numeric(dates["date"].dt.strftime("%Y%m%d")).astype("Int64")
dates["weekday"] = dates["date"].dt.day_name()
holidays = {
    "2022-04-15": "Good Friday",
    "2022-04-16": "Easter Saturday",
    "2022-04-17": "Easter Sunday",
    "2022-04-18": "Easter Monday",
    "2022-04-25": "Anzac Day",
    "2022-06-13": "Queen's Birthday",
}

def day_type(d, h):
    if pd.notna(h):
        return "Public holiday"
    elif  d.weekday() == 4:
        return "Friday"
    elif d.weekday() == 5:
        return "Saturday"
    elif d.weekday() == 6:
        return "Sunday"
    else:
        return "Weekday"

    
dates["holiday_name"] = dates["date"].dt.strftime("%Y-%m-%d").map(holidays)
dates["day_type"] = pd.Series([day_type(d, h) for d, h in zip(dates["date"], dates["holiday_name"])])
has_time = df[["arrival_time", "departure_time"]].notna().any(axis=1)
counts = df.loc[has_time, "service_date"].value_counts()
dates["has_data"] = dates["service_date"].isin(counts[counts >= 1000].index)
dates.to_sql("dates", con=con, if_exists='replace', index=False)

# Reads and executes the SQL views
con.executescript(open("sql/views.sql").read())
print("Database built successfully.")
con.close()