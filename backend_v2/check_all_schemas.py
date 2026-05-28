from sqlalchemy import inspect
from app.database import engine
from app.models.user import User
from app.models.patient import Patient
from app.models.health_data import HealthData
from app.models.alert import Alert
from app.models.emergency_event import EmergencyEvent
from app.models.emergency_contact import EmergencyContact
from app.models.geofence import Geofence
from app.models.geofence_event import GeofenceEvent
from app.models.medication import Medication, MedicationSchedule
from app.models.appointment import Appointment
from app.models.report import Report
from app.models.device import Device
from app.models.health_risk import HealthRiskEvent

def check_all():
    inspector = inspect(engine)
    models = [
        User, Patient, HealthData, Alert, EmergencyEvent, 
        EmergencyContact, Geofence, GeofenceEvent, Medication, 
        MedicationSchedule, Appointment, Report, Device, HealthRiskEvent
    ]
    
    print("--- SCHEMA AUDIT START ---")
    for model in models:
        table_name = model.__tablename__
        if not inspector.has_table(table_name):
            print(f"FAILED: '{table_name}' MISSING")
            continue
            
        model_cols = [c.name for c in model.__table__.columns]
        db_cols = [c['name'] for c in inspector.get_columns(table_name)]
        
        missing = set(model_cols) - set(db_cols)
        if missing:
            print(f"WARN:   '{table_name}' MISSING COLS: {missing}")
        else:
            print(f"PASSED: '{table_name}' OK")
    print("--- SCHEMA AUDIT END ---")

if __name__ == "__main__":
    check_all()
