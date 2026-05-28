from sqlalchemy import Column, Integer, Boolean, ForeignKey, DateTime, func
from ..database import Base

class DataSyncSettings(Base):
    __tablename__ = "data_sync_settings"
    
    id = Column(Integer, primary_key=True, index=True)
    patient_id = Column(Integer, ForeignKey("patients.id"))
    sync_heart_rate = Column(Boolean, default=True)
    sync_activity = Column(Boolean, default=True)
    sync_sleep = Column(Boolean, default=True)
    sync_location = Column(Boolean, default=True)
    sync_workouts = Column(Boolean, default=True)
    auto_sync_enabled = Column(Boolean, default=True)
    created_at = Column(DateTime(timezone=True), server_default=func.now())
