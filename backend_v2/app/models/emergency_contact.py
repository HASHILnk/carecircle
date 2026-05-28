from sqlalchemy import Column, Integer, String, ForeignKey, Boolean
from sqlalchemy.orm import relationship as db_relationship
from ..database import Base

class EmergencyContact(Base):
    __tablename__ = "emergency_contacts"
    
    id = Column(Integer, primary_key=True, index=True)
    name = Column(String, nullable=False)
    relationship = Column(String)
    phone = Column(String)
    email = Column(String)
    priority = Column(Integer, default=1)
    notes = Column(String, nullable=True)
    is_primary = Column(Boolean, default=False)
    
    patient_id = Column(Integer, ForeignKey("patients.id"))
    
    patient = db_relationship("Patient", backref="emergency_contacts")
