import psycopg2
try:
    conn = psycopg2.connect("postgresql://carecircle_user:Hashil%40123@localhost:5432/carecircle_db")
    cur = conn.cursor()
    cur.execute("ALTER TABLE devices RENAME COLUMN last_seen TO last_sync;")
    cur.execute("ALTER TABLE devices RENAME COLUMN user_id TO patient_id;")
    conn.commit()
    print("Columns renamed successfully!")
except Exception as e:
    print(f"Error: {e}")
finally:
    if 'conn' in locals():
        conn.close()
