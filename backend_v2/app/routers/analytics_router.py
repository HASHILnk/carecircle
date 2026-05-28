from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session
from ..database import get_db
from ..schemas.analytics_schema import HeartRateAnalytics, TemperatureAnalytics, ActivityAnalytics
from ..utils.analytics_utils import calculate_hr_analytics, calculate_temp_analytics, calculate_activity_analytics

router = APIRouter(prefix="/api/analytics", tags=["analytics"])

@router.get("/heart-rate/{patient_id}", response_model=HeartRateAnalytics)
def get_hr_analytics(
    patient_id: int, 
    range: str = Query("week", enum=["day", "week", "month"]),
    db: Session = Depends(get_db)
):
    return calculate_hr_analytics(db, patient_id, range)

@router.get("/temperature/{patient_id}", response_model=TemperatureAnalytics)
def get_temp_analytics(
    patient_id: int, 
    range: str = Query("week", enum=["day", "week", "month"]),
    db: Session = Depends(get_db)
):
    return calculate_temp_analytics(db, patient_id, range)

@router.get("/activity/{patient_id}", response_model=ActivityAnalytics)
def get_activity_analytics(patient_id: int, db: Session = Depends(get_db)):
    return calculate_activity_analytics(db, patient_id)
