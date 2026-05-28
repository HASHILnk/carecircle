from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from sqlalchemy import func
from typing import List
from datetime import datetime, date, timedelta
from ..database import get_db
from ..models.appointment import Appointment
from ..schemas.appointment_schema import AppointmentCreate, AppointmentResponse, AppointmentReschedule

router = APIRouter(prefix="/api/appointments", tags=["appointments"])

@router.post("/book", response_model=AppointmentResponse)
def book_appointment(appointment: AppointmentCreate, db: Session = Depends(get_db)):
    db_appointment = Appointment(**appointment.dict())
    db.add(db_appointment)
    db.commit()
    db.refresh(db_appointment)
    return db_appointment

@router.get("/upcoming/{patient_id}", response_model=List[AppointmentResponse])
def get_upcoming_appointments(patient_id: int, db: Session = Depends(get_db)):
    return db.query(Appointment).filter(
        Appointment.patient_id == patient_id,
        Appointment.status.in_(["UPCOMING", "RESCHEDULED"])
    ).order_by(Appointment.appointment_date.asc(), Appointment.appointment_time.asc()).all()

@router.put("/reschedule/{appointment_id}", response_model=AppointmentResponse)
def reschedule_appointment(appointment_id: int, reschedule_data: AppointmentReschedule, db: Session = Depends(get_db)):
    appointment = db.query(Appointment).filter(Appointment.id == appointment_id).first()
    if not appointment:
        raise HTTPException(status_code=404, detail="Appointment not found")
    
    appointment.appointment_date = reschedule_data.appointment_date
    appointment.appointment_time = reschedule_data.appointment_time
    appointment.status = "RESCHEDULED"
    db.commit()
    db.refresh(appointment)
    return appointment

@router.put("/complete/{appointment_id}", response_model=AppointmentResponse)
def complete_appointment(appointment_id: int, db: Session = Depends(get_db)):
    appointment = db.query(Appointment).filter(Appointment.id == appointment_id).first()
    if not appointment:
        raise HTTPException(status_code=404, detail="Appointment not found")
    
    appointment.status = "COMPLETED"
    db.commit()
    db.refresh(appointment)
    return appointment

@router.get("/history/{patient_id}", response_model=List[AppointmentResponse])
def get_appointment_history(patient_id: int, db: Session = Depends(get_db)):
    return db.query(Appointment).filter(
        Appointment.patient_id == patient_id,
        Appointment.status.in_(["COMPLETED", "CANCELLED"])
    ).order_by(Appointment.appointment_date.desc()).all()

@router.get("/stats/{patient_id}")
def get_appointment_stats(patient_id: int, db: Session = Depends(get_db)):
    today = date.today()
    week_end = today + timedelta(days=7)
    
    total_count = db.query(Appointment).filter(Appointment.patient_id == patient_id).count()
    upcoming_count = db.query(Appointment).filter(
        Appointment.patient_id == patient_id,
        Appointment.status.in_(["UPCOMING", "RESCHEDULED"])
    ).count()
    
    weekly_count = db.query(Appointment).filter(
        Appointment.patient_id == patient_id,
        Appointment.appointment_date >= today,
        Appointment.appointment_date <= week_end
    ).count()
    
    return {
        "total_appointments": total_count,
        "upcoming_appointments": upcoming_count,
        "appointments_this_week": weekly_count
    }
