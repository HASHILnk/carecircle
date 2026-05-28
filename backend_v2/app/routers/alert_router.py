from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from typing import List
from ..database import get_db, SessionLocal
from ..models.alert import Alert
from ..models.patient import Patient
from ..schemas.alert_schema import AlertResponse
from datetime import datetime

router = APIRouter(prefix="/api/alerts", tags=["alerts"])

@router.get("/", response_model=List[AlertResponse])
def get_active_alerts(db: Session = Depends(get_db)):
    return db.query(Alert).filter(Alert.status != "RESOLVED").all()

@router.get("/{patient_id}", response_model=List[AlertResponse])
def get_patient_alerts(patient_id: int, db: Session = Depends(get_db)):
    return db.query(Alert).filter(Alert.patient_id == patient_id).order_by(Alert.created_at.desc()).all()

@router.put("/{alert_id}/resolve", response_model=AlertResponse)
def resolve_alert(alert_id: int, db: Session = Depends(get_db)):
    alert = db.query(Alert).filter(Alert.id == alert_id).first()
    if not alert:
        raise HTTPException(status_code=404, detail="Alert not found")
    
    alert.status = "RESOLVED"
    alert.resolved_at = datetime.utcnow()
    db.commit()
    
    # Check if any other active alerts exist for this patient
    active_alerts = db.query(Alert).filter(
        Alert.patient_id == alert.patient_id,
        Alert.status == "ACTIVE"
    ).count()
    
    if active_alerts == 0:
        patient = db.query(Patient).filter(Patient.id == alert.patient_id).first()
        if patient:
            patient.status = "SAFE"
            db.commit()
            
    db.refresh(alert)
    return alert
