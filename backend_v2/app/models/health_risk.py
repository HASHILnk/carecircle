from sqlalchemy import Column, Integer, String, Boolean, ForeignKey, DateTime, func
from sqlalchemy.orm import relationship
from ..database import Base

class HealthRiskEvent(Base):
    __tablename__ = "health_risk_events"
    
    id = Column(Integer, primary_key=True, index=True)
    patient_id = Column(Integer, ForeignKey("patients.id"))
    risk_type = Column(String, nullable=False) # HIGH_HEART_RATE, FEVER_DETECTED, etc.
    severity = Column(String, nullable=False) # LOW, MEDIUM, HIGH, CRITICAL
    message = Column(String)
    detected_at = Column(DateTime(timezone=True), server_default=func.now())
    resolved = Column(Boolean, default=False)
    resolved_at = Column(DateTime(timezone=True))
    
    patient = relationship("Patient", backref="health_risk_events")
