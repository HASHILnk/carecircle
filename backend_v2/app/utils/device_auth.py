from fastapi import Header, HTTPException, Depends
from sqlalchemy.orm import Session
from ..database import get_db
from ..models.device import Device

def validate_device_auth(
    x_device_id: str = Header(...),
    x_api_key: str = Header(...),
    db: Session = Depends(get_db)
):
    device = db.query(Device).filter(
        Device.device_id == x_device_id,
        Device.api_key == x_api_key
    ).first()
    
    if not device:
        raise HTTPException(status_code=401, detail="Invalid Device ID or API Key")
    
    return device
