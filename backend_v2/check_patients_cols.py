import psycopg2
try:
    conn = psycopg2.connect("postgresql://carecircle_user:Hashil%40123@localhost:5432/carecircle_db")
    cur = conn.cursor()
    cur.execute("SELECT column_name FROM information_schema.columns WHERE table_name = 'patients';")
    rows = cur.fetchall()
    print("Patients table columns:", [row[0] for row in rows])
except Exception as e:
    print(f"Error: {e}")
finally:
    if 'conn' in locals():
        conn.close()
