import psycopg2
import os
from dotenv import load_dotenv

load_dotenv()

DATABASE_URL = os.getenv("DATABASE_URL", "postgresql://carecircle_user:Hashil%40123@localhost:5432/carecircle_db")

def migrate():
    try:
        conn = psycopg2.connect(DATABASE_URL)
        cur = conn.cursor()
        
        # Add columns if they don't exist
        cur.execute("ALTER TABLE reports ADD COLUMN IF NOT EXISTS healthcare_provider VARCHAR;")
        cur.execute("ALTER TABLE reports ADD COLUMN IF NOT EXISTS category VARCHAR;")
        
        conn.commit()
        print("✅ Migration successful: Added healthcare_provider and category to reports table.")
        cur.close()
        conn.close()
    except Exception as e:
        print(f"❌ Migration failed: {e}")

if __name__ == "__main__":
    migrate()
