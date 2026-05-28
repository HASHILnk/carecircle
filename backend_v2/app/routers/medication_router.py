from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from sqlalchemy import func
from typing import List
from ..database import get_db
from ..models.medication import Medication, MedicationSchedule
from ..models.patient import Patient
from ..schemas.medication_schema import MedicationCreate, MedicationResponse, MedicationScheduleResponse, MedicationAdherenceResponse
from ..utils.medication_utils import generate_medication_schedules, calculate_adherence
from datetime import datetime, date

router = APIRouter(prefix="/api/medication", tags=["medication"])

@router.post("/add", response_model=MedicationResponse)
def add_medication(medication: MedicationCreate, db: Session = Depends(get_db)):
    db_medication = Medication(**medication.dict())
    db.add(db_medication)
    db.commit()
    db.refresh(db_medication)
    
    # Automatically generate schedules
    generate_medication_schedules(db, db_medication)
    
    return db_medication

@router.get("/list/{patient_id}", response_model=List[MedicationResponse])
def get_medications(patient_id: int, db: Session = Depends(get_db)):
    return db.query(Medication).filter(Medication.patient_id == patient_id).all()

@router.put("/update/{medication_id}", response_model=MedicationResponse)
def update_medication(medication_id: int, medication_update: MedicationCreate, db: Session = Depends(get_db)):
    db_medication = db.query(Medication).filter(Medication.id == medication_id).first()
    if not db_medication:
        raise HTTPException(status_code=404, detail="Medication not found")
    
    # Update fields
    for key, value in medication_update.dict().items():
        setattr(db_medication, key, value)
    
    db.commit()
    db.refresh(db_medication)
    
    # Regenerate schedules to reflect updates (e.g. time/frequency changes)
    generate_medication_schedules(db, db_medication)
    
    return db_medication

@router.get("/today/{patient_id}", response_model=List[MedicationScheduleResponse])
def get_todays_schedules(patient_id: int, db: Session = Depends(get_db)):
    today = date.today()
    return db.query(MedicationSchedule).join(Medication).filter(
        Medication.patient_id == patient_id,
        func.date(MedicationSchedule.scheduled_time) == today
    ).order_by(MedicationSchedule.scheduled_time.asc()).all()

@router.put("/take/{schedule_id}", response_model=MedicationScheduleResponse)
def take_medication(schedule_id: int, db: Session = Depends(get_db)):
    schedule = db.query(MedicationSchedule).filter(MedicationSchedule.id == schedule_id).first()
    if not schedule:
        raise HTTPException(status_code=404, detail="Medication schedule not found")
    
    schedule.status = "TAKEN"
    schedule.taken_time = datetime.now()
    db.commit()
    db.refresh(schedule)
    return schedule

@router.put("/skip/{schedule_id}", response_model=MedicationScheduleResponse)
def skip_medication(schedule_id: int, db: Session = Depends(get_db)):
    schedule = db.query(MedicationSchedule).filter(MedicationSchedule.id == schedule_id).first()
    if not schedule:
        raise HTTPException(status_code=404, detail="Medication schedule not found")
    
    schedule.status = "SKIPPED"
    db.commit()
    db.refresh(schedule)
    return schedule

@router.get("/history/{patient_id}")
def get_medication_history(patient_id: int, db: Session = Depends(get_db)):
    schedules = db.query(MedicationSchedule).join(Medication).filter(
        Medication.patient_id == patient_id
    ).order_by(MedicationSchedule.scheduled_time.desc()).all()
    
    adherence = calculate_adherence(db, patient_id)
    
    return {
        "adherence": adherence,
        "history": schedules
    }

@router.delete("/delete/{medication_id}")
def delete_medication(medication_id: int, db: Session = Depends(get_db)):
    medication = db.query(Medication).filter(Medication.id == medication_id).first()
    if not medication:
        raise HTTPException(status_code=404, detail="Medication not found")
    
    db.delete(medication)
    db.commit()
    return {"message": "Medication and its schedules deleted successfully"}
