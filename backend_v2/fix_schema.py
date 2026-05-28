import sys
import os
# Add the current directory to sys.path to allow importing from 'app'
sys.path.append(os.getcwd())

from sqlalchemy import text
from app.database import engine, Base
from app.models.user import User
from app.models.patient import Patient
from app.models.health_data import HealthData
from app.models.health_risk import HealthRiskEvent
from app.models.device import Device
from app.models.geofence import Geofence
from app.models.geofence_event import GeofenceEvent
from app.models.alert import Alert
from app.models.emergency_event import EmergencyEvent

def fix_schema():
    print("🚀 Starting database schema fix...")
    
    # Tables to drop in order of dependencies (child tables first)
    tables_to_drop = [
        "emergency_events",
        "geofence_events",
        "alerts",
        "health_risk_events",
        "health_data",
        "geofences",
        "devices",
        "patients",
        "users"
    ]
    
    with engine.connect() as conn:
        print("🗑️ Dropping existing tables...")
        for table in tables_to_drop:
            try:
                conn.execute(text(f"DROP TABLE IF EXISTS {table} CASCADE;"))
                print(f"  - Dropped {table}")
            except Exception as e:
                print(f"  - Error dropping {table}: {e}")
        conn.commit()
    
    print("🏗️ Creating new tables from models...")
    Base.metadata.create_all(bind=engine)
    print("✅ Database schema recreation complete!")

if __name__ == "__main__":
    fix_schema()
