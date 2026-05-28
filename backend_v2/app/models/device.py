from sqlalchemy import Column, Integer, String, ForeignKey, DateTime, func
from sqlalchemy.orm import relationship
from ..database import Base

class Device(Base):
    __tablename__ = "devices"
    
    id = Column(Integer, primary_key=True, index=True)
    device_id = Column(String, unique=True, index=True, nullable=False)
    api_key = Column(String, unique=True, index=True)
    battery_level = Column(Integer, default=100)
    status = Column(String, default="offline")
    firmware_version = Column(String)
    last_sync = Column(DateTime(timezone=True), onupdate=func.now())
    
    patient_id = Column(Integer, ForeignKey("patients.id"))
    
    patient = relationship("Patient", backref="devices")
