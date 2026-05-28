from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from typing import List
from datetime import datetime
from ..database import get_db
from ..models.health_risk import HealthRiskEvent
from ..schemas.health_risk_schema import HealthRiskResponse

router = APIRouter(prefix="/api/ai", tags=["AI Health Risks"])

@router.get("/risks/{patient_id}", response_model=List[HealthRiskResponse])
def get_active_risks(patient_id: int, db: Session = Depends(get_db)):
    return db.query(HealthRiskEvent).filter(
        HealthRiskEvent.patient_id == patient_id,
        HealthRiskEvent.resolved == False
    ).order_by(HealthRiskEvent.detected_at.desc()).all()

@router.put("/resolve/{risk_id}")
def resolve_risk(risk_id: int, db: Session = Depends(get_db)):
    risk = db.query(HealthRiskEvent).filter(HealthRiskEvent.id == risk_id).first()
    if not risk:
        raise HTTPException(status_code=404, detail="Risk event not found")
    
    risk.resolved = True
    risk.resolved_at = datetime.now()
    db.commit()
    return {"message": "Risk resolved successfully"}
