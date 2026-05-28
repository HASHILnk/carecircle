from sqlalchemy import Column, Integer, String, ForeignKey, DateTime, func, Boolean
from sqlalchemy.orm import relationship
from ..database import Base

class EmergencyEvent(Base):
    __tablename__ = "emergency_events"
    
    id = Column(Integer, primary_key=True, index=True)
    emergency_status = Column(String, default="PENDING")  # PENDING, RESPONDED, ESCALATED, COMPLETED
    response_received = Column(Boolean, default=False)
    countdown_seconds = Column(Integer, default=30)
    
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    expires_at = Column(DateTime(timezone=True))
    resolved_at = Column(DateTime(timezone=True))
    
    patient_id = Column(Integer, ForeignKey("patients.id"))
    alert_id = Column(Integer, ForeignKey("alerts.id"))
    emergency_contact_id = Column(Integer, ForeignKey("emergency_contacts.id"), nullable=True)
    
    patient = relationship("Patient", backref="emergency_events")
    alert = relationship("Alert", backref="emergency_events")
    emergency_contact = relationship("EmergencyContact", backref="emergency_events")
