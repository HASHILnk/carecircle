from sqlalchemy import Column, Integer, String, ForeignKey, DateTime, func
from sqlalchemy.orm import relationship
from ..database import Base

class Alert(Base):
    __tablename__ = "alerts"
    
    id = Column(Integer, primary_key=True, index=True)
    alert_type = Column(String, nullable=False)  # FALL_DETECTED, HIGH_HEART_RATE, etc.
    alert_message = Column(String)
    status = Column(String, default="ACTIVE")  # ACTIVE, RESOLVED, ESCALATED
    
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    resolved_at = Column(DateTime(timezone=True))
    
    patient_id = Column(Integer, ForeignKey("patients.id"))
    device_id = Column(Integer, ForeignKey("devices.id"))
    
    patient = relationship("Patient", backref="alerts")
    device = relationship("Device", backref="alerts")
