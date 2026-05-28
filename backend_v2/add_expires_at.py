from sqlalchemy import text
from app.database import engine

def add_expires_at():
    with engine.connect() as conn:
        print("Checking/Adding expires_at to emergency_events table...")
        
        try:
            conn.execute(text("ALTER TABLE emergency_events ADD COLUMN expires_at TIMESTAMP WITH TIME ZONE"))
            conn.commit()
            print("Added 'expires_at' column.")
        except Exception as e:
            if "already exists" in str(e):
                print("'expires_at' column already exists.")
            else:
                print(f"Error adding 'expires_at': {e}")

if __name__ == "__main__":
    add_expires_at()
    print("Done!")
