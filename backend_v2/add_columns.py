from sqlalchemy import text
from app.database import engine

def add_columns():
    with engine.connect() as conn:
        print("Checking/Adding columns to emergency_contacts table...")
        
        # Add 'notes' column
        try:
            conn.execute(text("ALTER TABLE emergency_contacts ADD COLUMN notes VARCHAR"))
            conn.commit()
            print("Added 'notes' column.")
        except Exception as e:
            if "already exists" in str(e):
                print("'notes' column already exists.")
            else:
                print(f"Error adding 'notes': {e}")

        # Add 'is_primary' column
        try:
            conn.execute(text("ALTER TABLE emergency_contacts ADD COLUMN is_primary BOOLEAN DEFAULT FALSE"))
            conn.commit()
            print("Added 'is_primary' column.")
        except Exception as e:
            if "already exists" in str(e):
                print("'is_primary' column already exists.")
            else:
                print(f"Error adding 'is_primary': {e}")

if __name__ == "__main__":
    add_columns()
    print("Done!")
