from fastapi import APIRouter, Depends, HTTPException, Body
from sqlalchemy.orm import Session
from typing import List
from ..database import get_db
from ..models.emergency_event import EmergencyEvent
from ..models.emergency_contact import EmergencyContact
from ..models.alert import Alert
from ..schemas.emergency_schema import EmergencyContactCreate, EmergencyContactResponse, EmergencyEventResponse
from datetime import datetime

router = APIRouter(prefix="/api/emergency", tags=["emergency"])

@router.post("/contact/add", response_model=EmergencyContactResponse)
def add_emergency_contact(contact: EmergencyContactCreate, db: Session = Depends(get_db)):
    new_contact = EmergencyContact(**contact.dict())
    db.add(new_contact)
    db.commit()
    db.refresh(new_contact)
    return new_contact

@router.get("/contact/{patient_id}", response_model=List[EmergencyContactResponse])
def get_emergency_contacts(patient_id: int, db: Session = Depends(get_db)):
    return db.query(EmergencyContact).filter(EmergencyContact.patient_id == patient_id).all()

@router.post("/respond", response_model=EmergencyEventResponse)
def respond_to_emergency(emergency_event_id: int, db: Session = Depends(get_db)):
    event = db.query(EmergencyEvent).filter(EmergencyEvent.id == emergency_event_id).first()
    if not event:
        raise HTTPException(status_code=404, detail="Emergency event not found")
    
    event.emergency_status = "RESPONDED"
    event.response_received = True
    event.resolved_at = datetime.utcnow()
    db.commit()
    
    # Also resolve the associated alert
    alert = db.query(Alert).filter(Alert.id == event.alert_id).first()
    if alert:
        alert.status = "RESOLVED"
        alert.resolved_at = datetime.utcnow()
        db.commit()
        
    db.refresh(event)
    return event

@router.get("/contact/active/{patient_id}", response_model=List[EmergencyEventResponse])
def get_active_emergencies(patient_id: int, db: Session = Depends(get_db)):
    return db.query(EmergencyEvent).filter(
        EmergencyEvent.patient_id == patient_id,
        EmergencyEvent.emergency_status.in_(["PENDING", "ESCALATED"])
    ).order_by(EmergencyEvent.id.desc()).all()

@router.post("/contact/cancel-alert/{patient_id}")
def cancel_active_alert(patient_id: int, db: Session = Depends(get_db)):
    """
    Called when 'I AM OK' is pressed in the app.
    Cancels any PENDING or ESCALATED alerts.
    """
    active_events = db.query(EmergencyEvent).filter(
        EmergencyEvent.patient_id == patient_id,
        EmergencyEvent.emergency_status.in_(["PENDING", "ESCALATED"])
    ).all()
    
    if not active_events:
        return {"message": "No active alerts to cancel"}
    
    for event in active_events:
        event.emergency_status = "CANCELLED"
        event.response_received = True
        event.resolved_at = datetime.utcnow()
        
        # Also resolve the associated alert
        alert = db.query(Alert).filter(Alert.id == event.alert_id).first()
        if alert:
            alert.status = "RESOLVED"
            alert.resolved_at = datetime.utcnow()
            
    db.commit()

    # Reset patient status to SAFE
    from ..models.patient import Patient
    patient = db.query(Patient).filter(Patient.id == patient_id).first()
    if patient:
        patient.status = "SAFE"
        db.commit()

    return {"message": f"Successfully cancelled {len(active_events)} alerts"}

@router.patch("/settings/{patient_id}")
def update_emergency_settings(patient_id: int, delay: int = Body(..., embed=True), db: Session = Depends(get_db)):
    """
    Updates the emergency response delay for the patient.
    """
    from ..models.patient import Patient
    patient = db.query(Patient).filter(Patient.id == patient_id).first()
    if not patient:
        raise HTTPException(status_code=404, detail="Patient not found")
    
    patient.emergency_delay = delay
    db.commit()
    return {"message": "Emergency settings updated", "delay": delay}
