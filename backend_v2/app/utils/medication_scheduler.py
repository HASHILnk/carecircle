import asyncio
from datetime import datetime
from sqlalchemy.orm import Session
from ..database import SessionLocal
from ..models.medication import MedicationSchedule, Medication
from ..models.patient import Patient
from .notifications import send_emergency_notification

async def run_medication_reminder_task():
    """
    Background task that runs every minute to check for DUE medications.
    """
    print("🕒 Medication Reminder Task Started")
    while True:
        db: Session = SessionLocal()
        try:
            now = datetime.now()
            
            # 1. Update UPCOMING to DUE
            due_schedules = db.query(MedicationSchedule).filter(
                MedicationSchedule.status == "UPCOMING",
                MedicationSchedule.scheduled_time <= now
            ).all()
            
            for schedule in due_schedules:
                schedule.status = "DUE"
                db.commit()
                
                # Trigger reminder notification
                medication = db.query(Medication).filter(Medication.id == schedule.medication_id).first()
                if medication and medication.reminder_enabled:
                    patient = db.query(Patient).filter(Patient.id == medication.patient_id).first()
                    patient_name = patient.name if patient else f"Patient {medication.patient_id}"
                    msg = f"Time to take {medication.medicine_name} ({medication.dosage})"
                    await send_emergency_notification(patient_name, msg)
            
            # 2. Update DUE to MISSED if more than 2 hours late
            from datetime import timedelta
            missed_schedules = db.query(MedicationSchedule).filter(
                MedicationSchedule.status == "DUE",
                MedicationSchedule.scheduled_time < (now - timedelta(hours=2))
            ).all()
            
            for schedule in missed_schedules:
                schedule.status = "MISSED"
                db.commit()
                print(f"❌ Dose MISSED for Medication {schedule.medication_id} at {schedule.scheduled_time}")
                
        except Exception as e:
            print(f"❌ Error in medication reminder task: {e}")
        finally:
            db.close()
            
        await asyncio.sleep(60)  # Wait 1 minute
