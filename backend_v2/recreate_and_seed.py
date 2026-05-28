from app.database import engine, Base, SessionLocal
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
from datetime import datetime, date, timedelta
from sqlalchemy import text

def recreate_and_seed():
    db = SessionLocal()
    try:
        print("🛑 Dropping problematic tables...")
        # Order matters for foreign keys
        tables_to_drop = [
            "medication_schedules",
            "medications",
            "appointments",
            "emergency_events",
            "emergency_contacts",
            "alerts",
            "health_risk_events"
        ]
        
        for table in tables_to_drop:
            db.execute(text(f"DROP TABLE IF EXISTS {table} CASCADE"))
        db.commit()

        print("🏗️ Creating all tables from models...")
        Base.metadata.create_all(bind=engine)

        print("🌱 Seeding test data...")
        
        # 1. Ensure Patient 1 exists
        patient = db.query(Patient).filter(Patient.id == 1).first()
        if not patient:
            patient = Patient(id=1, name="John Doe", age=65, gender="Male", medical_conditions="Hypertension, Diabetes")
            db.add(patient)
            db.commit()
            db.refresh(patient)
        
        # 2. Link Device
        device_id = "ESP32_ABC123"
        api_key = "esp32_sNq6CqEiur6uQFBmv65ajJkeZyum2Jdk"
        device = db.query(Device).filter(Device.device_id == device_id).first()
        if not device:
            device = Device(
                device_id=device_id,
                api_key=api_key,
                patient_id=patient.id,
                status="online",
                battery_level=88
            )
            db.add(device)
            db.commit()
            db.refresh(device)

        # 3. Seed Emergency Contacts
        contacts = [
            EmergencyContact(name="Alice Smith", relationship="Daughter", phone="555-0101", priority=1, patient_id=patient.id),
            EmergencyContact(name="Bob Jones", relationship="Son", phone="555-0102", priority=2, patient_id=patient.id)
        ]
        db.add_all(contacts)

        # 4. Seed Medications
        today = date.today()
        meds = [
            Medication(medicine_name="Lisinopril", dosage="10mg", frequency="Once daily", start_date=today, patient_id=patient.id),
            Medication(medicine_name="Metformin", dosage="500mg", frequency="Twice daily", start_date=today, patient_id=patient.id)
        ]
        db.add_all(meds)
        db.commit()

        # 5. Seed Appointments
        appointments = [
            Appointment(
                patient_id=patient.id,
                doctor_name="Dr. Miller",
                doctor_specialty="Cardiologist",
                appointment_date=today + timedelta(days=2),
                appointment_time="10:30 AM",
                location="City General Hospital",
                consultation_type="Checkup",
                status="UPCOMING"
            ),
            Appointment(
                patient_id=patient.id,
                doctor_name="Dr. Sarah",
                doctor_specialty="Endocrinologist",
                appointment_date=today + timedelta(days=5),
                appointment_time="02:00 PM",
                location="Westside Clinic",
                consultation_type="Follow-up",
                status="UPCOMING"
            )
        ]
        db.add_all(appointments)

        # 6. Initial Vitals
        vitals = HealthData(
            patient_id=patient.id,
            heart_rate=75.0,
            blood_oxygen=97.0,
            body_temperature=36.8,
            fall_detected=False,
            latitude=9.9312,
            longitude=76.2673
        )
        db.add(vitals)

        db.commit()
        print("✅ Database successfully synchronized and seeded!")

    except Exception as e:
        print(f"❌ Error during recreation/seeding: {e}")
        db.rollback()
    finally:
        db.close()

if __name__ == "__main__":
    recreate_and_seed()
