import psycopg2

try:
    conn = psycopg2.connect("postgresql://carecircle_user:Hashil%40123@localhost:5432/carecircle_db")
    cur = conn.cursor()
    # Try renaming last_seen to last_sync
    try:
        cur.execute("ALTER TABLE devices RENAME COLUMN last_seen TO last_sync;")
        print("Renamed last_seen to last_sync")
    except psycopg2.errors.UndefinedColumn:
        conn.rollback()
        print("last_seen column not found, might be already renamed.")
    
    # Try renaming user_id to patient_id
    try:
        cur.execute("ALTER TABLE devices RENAME COLUMN user_id TO patient_id;")
        print("Renamed user_id to patient_id")
    except psycopg2.errors.UndefinedColumn:
        conn.rollback()
        print("user_id column not found, might be already renamed.")
    except Exception as e:
        conn.rollback()
        print(f"Error renaming user_id: {e}")

    conn.commit()
    print("Database columns fixed.")
except Exception as e:
    print(f"Connection/execution error: {e}")
finally:
    if 'conn' in locals():
        conn.close()
