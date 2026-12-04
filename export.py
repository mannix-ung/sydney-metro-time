import glob, os, sqlite3
import pandas as pd

con = sqlite3.connect("data/metro.db")
os.makedirs("exports", exist_ok=True)   # creates the folder if it doesn't exist

for path in sorted(glob.glob("sql/0*.sql")):              # 0 to 7
    name = os.path.splitext(os.path.basename(path))[0]    
    df = pd.read_sql(open(path).read(), con)
    df.to_csv(f"exports/{name}.csv", index=False)
    print(name, len(df), "rows")

con.close()