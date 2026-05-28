from sqlalchemy import inspect
from ..database import engine
from ..models.user import User
from ..models.patient import Patient
from ..models.health_data import HealthData
from ..models.alert import Alert
from ..models.emergency_event import EmergencyEvent
from ..models.emergency_contact import EmergencyContact
from ..models.geofence import Geofence
from ..models.geofence_event import GeofenceEvent
from ..models.medication import Medication, MedicationSchedule
from ..models.appointment import Appointment
from ..models.report import Report
from ..models.device import Device
from ..models.health_risk import HealthRiskEvent


def validate_db_schema():
    print("🚦 Checking database schema consistency...")
    inspector = inspect(engine)
    
    models = [
        User, Patient, HealthData, Alert, EmergencyEvent, 
        EmergencyContact, Geofence, GeofenceEvent, Medication, 
        MedicationSchedule, Appointment, Report, Device, HealthRiskEvent
    ]
    
    mismatches = 0
    for model in models:
        table_name = model.__tablename__
        if not inspector.has_table(table_name):
            print(f"❌ Table '{table_name}' MISSING in database!")
            mismatches += 1
            continue
            
        model_cols = [c.name for c in model.__table__.columns]
        db_cols = [c['name'] for c in inspector.get_columns(table_name)]
        
        missing = set(model_cols) - set(db_cols)
        if missing:
            print(f"⚠️ Table '{table_name}' is missing columns: {missing}")
            mismatches += 1
            
    if mismatches == 0:
        print("✅ All table schemas match models.")
    else:
        print(f"❌ Found {mismatches} schema mismatches!")
