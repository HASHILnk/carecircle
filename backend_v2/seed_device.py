from app.database import SessionLocal
from app.models.device import Device
from app.models.patient import Patient
from app.models.health_data import HealthData
from app.models.alert import Alert
from datetime import datetime

def seed():
    db = SessionLocal()
    try:
        # 1. Ensure Patient 1 exists
        patient = db.query(Patient).filter(Patient.id == 1).first()
        if not patient:
            print("Creating Patient 1...")
            patient = Patient(id=1, name="John Doe", age=65, gender="Male", medical_conditions="Hypertension")
            db.add(patient)
            db.commit()
            db.refresh(patient)
        
        # 2. Create Device for Patient 1
        device_id = "ESP32_ABC123"
        api_key = "esp32_sNq6CqEiur6uQFBmv65ajJkeZyum2Jdk"
        
        device = db.query(Device).filter(Device.device_id == device_id).first()
        if not device:
            print(f"Linking device {device_id} to Patient 1...")
            device = Device(
                device_id=device_id,
                api_key=api_key,
                patient_id=patient.id,
                status="online",
                battery_level=85,
                firmware_version="1.0.0"
            )
            db.add(device)
            db.commit()
            db.refresh(device)
        else:
            print(f"Device {device_id} already exists.")
            # Update key just in case
            device.api_key = api_key
            device.patient_id = patient.id
            db.commit()

        # 3. Add initial health data if none exists
        latest_health = db.query(HealthData).filter(HealthData.patient_id == patient.id).first()
        if not latest_health:
            print("Seeding initial health data...")
            health = HealthData(
                patient_id=patient.id,
                heart_rate=72.0,
                blood_oxygen=98.0,
                body_temperature=36.6,
                fall_detected=False,
                latitude=9.9312,
                longitude=76.2673
            )
            db.add(health)
            db.commit()

        # 4. Add initial alert if none exists
        latest_alert = db.query(Alert).filter(Alert.patient_id == patient.id).first()
        if not latest_alert:
            print("Seeding initial alert...")
            alert = Alert(
                patient_id=patient.id,
                device_id=device.id,
                alert_type="SYSTEM_READY",
                alert_message="Health monitoring system initialized",
                status="RESOLVED"
            )
            db.add(alert)
            db.commit()

        print("✅ Seeding successful!")
    except Exception as e:
        print(f"❌ Seeding failed: {e}")
        db.rollback()
    finally:
        db.close()

if __name__ == "__main__":
    seed()
