from sqlalchemy import Column, Integer, String, ForeignKey, Text
from sqlalchemy.orm import relationship
from ..database import Base

class Patient(Base):
    __tablename__ = "patients"
    
    id = Column(Integer, primary_key=True, index=True)
    name = Column(String, nullable=False)
    age = Column(Integer)
    gender = Column(String)
    medical_conditions = Column(Text)
    status = Column(String, default="SAFE")  # SAFE, EMERGENCY
    emergency_delay = Column(Integer, default=30)  # Default 30s before call/SMS
    
    caregiver_id = Column(Integer, ForeignKey("users.id"))
    
    caregiver = relationship("User", backref="patients")
