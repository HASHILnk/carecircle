from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from typing import List
from ..database import get_db
from ..models.geofence import Geofence
from ..schemas.geofence_schema import GeofenceCreate, GeofenceResponse, GeofenceUpdate

router = APIRouter(prefix="/api/geofence", tags=["geofence"])

@router.post("/create", response_model=GeofenceResponse)
def create_geofence(fence: GeofenceCreate, db: Session = Depends(get_db)):
    new_fence = Geofence(**fence.dict())
    db.add(new_fence)
    db.commit()
    db.refresh(new_fence)
    return new_fence

@router.get("/{patient_id}", response_model=List[GeofenceResponse])
def get_patient_geofences(patient_id: int, db: Session = Depends(get_db)):
    return db.query(Geofence).filter(Geofence.patient_id == patient_id).all()

@router.put("/update/{zone_id}", response_model=GeofenceResponse)
def update_geofence(zone_id: int, fence_update: GeofenceUpdate, db: Session = Depends(get_db)):
    db_fence = db.query(Geofence).filter(Geofence.id == zone_id).first()
    if not db_fence:
        raise HTTPException(status_code=404, detail="Geofence not found")
    
    update_data = fence_update.dict(exclude_unset=True)
    for key, value in update_data.items():
        setattr(db_fence, key, value)
        
    db.commit()
    db.refresh(db_fence)
    return db_fence

@router.delete("/delete/{zone_id}")
def delete_geofence(zone_id: int, db: Session = Depends(get_db)):
    db_fence = db.query(Geofence).filter(Geofence.id == zone_id).first()
    if not db_fence:
        raise HTTPException(status_code=404, detail="Geofence not found")
    
    db.delete(db_fence)
    db.commit()
    return {"message": "Geofence deleted successfully"}
