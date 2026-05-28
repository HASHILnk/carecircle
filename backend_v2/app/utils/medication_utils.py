from datetime import datetime, date, timedelta, time
from typing import List
from ..models.medication import Medication, MedicationSchedule
from sqlalchemy.orm import Session

def generate_medication_schedules(db: Session, medication: Medication):
    """
    Generate MedicationSchedule entries from start_date to end_date based on frequency.
    If schedules already exist, it will replace future (UPCOMING/DUE) ones.
    """
    # 1. Clear existing upcoming/due schedules for this medication to handle updates
    db.query(MedicationSchedule).filter(
        MedicationSchedule.medication_id == medication.id,
        MedicationSchedule.status.in_(["UPCOMING", "DUE"])
    ).delete(synchronize_session=False)

    # 2. Define time slots based on frequency
    freq_map = {
        "1 time daily": [time(8, 0)],
        "2 times daily": [time(8, 0), time(20, 0)],
        "3 times daily": [time(8, 0), time(14, 0), time(20, 0)],
        "4 times daily": [time(8, 0), time(12, 0), time(16, 0), time(20, 0)],
    }
    
    # Use preferred times if provided, otherwise fallback to defaults
    if medication.preferred_times:
        try:
            times = [datetime.strptime(t.strip(), "%H:%M").time() for t in medication.preferred_times.split(",")]
        except ValueError:
            times = freq_map.get(medication.frequency.lower(), [time(8, 0)])
    else:
        times = freq_map.get(medication.frequency.lower(), [time(8, 0)])
    
    current_date = medication.start_date
    # Limit generation to 30 days if no end_date
    end_date = medication.end_date or (date.today() + timedelta(days=30))
    
    # Ensure current_date is at least today for schedule generation if it's an update
    if current_date < date.today():
        current_date = date.today()

    while current_date <= end_date:
        for t in times:
            scheduled_dt = datetime.combine(current_date, t)
            
            # Only add if it's in the future relative to now
            # We use naive comparison as both are likely local or same tz
            if scheduled_dt > datetime.now():
                new_schedule = MedicationSchedule(
                    medication_id=medication.id,
                    scheduled_time=scheduled_dt,
                    status="UPCOMING"
                )
                db.add(new_schedule)
        current_date = current_date + timedelta(days=1)
    
    db.commit()

def calculate_adherence(db: Session, patient_id: int) -> dict:
    """
    Calculate adherence percentage (Taken / (Taken + Missed + Due)).
    """
    # Get all past and current schedules for the patient's medications
    schedules = db.query(MedicationSchedule).join(Medication).filter(
        Medication.patient_id == patient_id,
        MedicationSchedule.status.in_(["TAKEN", "MISSED", "DUE"])
    ).all()
    
    if not schedules:
        return {"percentage": 100.0, "total": 0, "taken": 0}
    
    total = len(schedules)
    taken = sum(1 for s in schedules if s.status == "TAKEN")
    
    percentage = (taken / total) * 100.0 if total > 0 else 100.0
    return {"percentage": round(float(percentage), 2), "total": total, "taken": taken}
