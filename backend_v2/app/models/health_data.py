from sqlalchemy import Column, Integer, Float, Boolean, ForeignKey, DateTime, func
from sqlalchemy.orm import relationship
from ..database import Base

class HealthData(Base):
    __tablename__ = "health_data"
    
    id = Column(Integer, primary_key=True, index=True)
    heart_rate = Column(Float)
    blood_oxygen = Column(Float)
    body_temperature = Column(Float)
    step_count = Column(Integer, default=0)
    fall_detected = Column(Boolean, default=False)
    latitude = Column(Float)
    longitude = Column(Float)
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    
    patient_id = Column(Integer, ForeignKey("patients.id"))
    
    patient = relationship("Patient", backref="health_metrics")
