from sqlalchemy import inspect, text
from app.database import engine, SessionLocal
from app.models.patient import Patient
from app.models.user import User
from app.models.device import Device
from app.models.health_data import HealthData
from app.models.alert import Alert
from app.models.emergency_event import EmergencyEvent
from app.models.emergency_contact import EmergencyContact
from app.models.geofence import Geofence
from app.models.geofence_event import GeofenceEvent
from app.models.medication import Medication, MedicationSchedule
from app.models.appointment import Appointment
from app.models.report import Report
from app.models.health_risk import HealthRiskEvent

def fix_schema():
    print("🔧 Starting database schema synchronization...")
    inspector = inspect(engine)
    db = SessionLocal()
    
    models = [
        User, Patient, HealthData, Alert, EmergencyEvent, 
        EmergencyContact, Geofence, GeofenceEvent, Medication, 
        MedicationSchedule, Appointment, Report, Device, HealthRiskEvent
    ]
    
    try:
        for model in models:
            table_name = model.__tablename__
            if not inspector.has_table(table_name):
                print(f"⏩ Table '{table_name}' does not exist. create_all() will handle it.")
                continue
                
            # Get columns from model and DB
            model_cols = {c.name: c for c in model.__table__.columns}
            db_cols = [c['name'] for c in inspector.get_columns(table_name)]
            
            missing_col_names = set(model_cols.keys()) - set(db_cols)
            
            for col_name in missing_col_names:
                col = model_cols[col_name]
                print(f"➕ Adding missing column '{col_name}' to table '{table_name}'...")
                
                # Determine type for SQL
                raw_type = str(col.type).upper()
                if "INTEGER" in raw_type:
                    sql_type = "INTEGER"
                elif "VARCHAR" in raw_type:
                    length = getattr(col.type, 'length', 255)
                    sql_type = f"VARCHAR({length})"
                elif "TEXT" in raw_type:
                    sql_type = "TEXT"
                elif "BOOLEAN" in raw_type:
                    sql_type = "BOOLEAN"
                elif "TIMESTAMP" in raw_type or "DATETIME" in raw_type:
                    sql_type = "TIMESTAMP"
                else:
                    sql_type = raw_type

                default_clause = ""
                if col.default is not None and hasattr(col.default, 'arg'):
                    if not callable(col.default.arg):
                        arg = col.default.arg
                        if isinstance(arg, str):
                            default_clause = f" DEFAULT '{arg}'"
                        else:
                            default_clause = f" DEFAULT {arg}"

                # Execute ALTER TABLE
                sql = f'ALTER TABLE "{table_name}" ADD COLUMN "{col_name}" {sql_type}{default_clause};'
                db.execute(text(sql))
                print(f"✅ Added '{col_name}' successfully.")
        
        db.commit()
        print("🎉 Database synchronization complete!")
        
    except Exception as e:
        db.rollback()
        print(f"❌ Error syncing database: {e}")
    finally:
        db.close()

if __name__ == "__main__":
    fix_schema()
