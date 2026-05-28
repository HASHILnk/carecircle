from sqlalchemy import Column, Integer, String, Boolean, ForeignKey, DateTime, Date, func
from sqlalchemy.orm import relationship
from ..database import Base

class Medication(Base):
    __tablename__ = "medications"
    
    id = Column(Integer, primary_key=True, index=True)
    medicine_name = Column(String, nullable=False)
    dosage = Column(String)
    frequency = Column(String)  # e.g., "3 times daily"
    start_date = Column(Date)
    end_date = Column(Date)
    preferred_times = Column(String, nullable=True)  # Comma-separated times like "08:00,20:00"
    reminder_enabled = Column(Boolean, default=True)
    notes = Column(String)
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    
    patient_id = Column(Integer, ForeignKey("patients.id"))
    
    patient = relationship("Patient", backref="medications")
    schedules = relationship("MedicationSchedule", back_populates="medication", cascade="all, delete-orphan")

class MedicationSchedule(Base):
    __tablename__ = "medication_schedules"
    
    id = Column(Integer, primary_key=True, index=True)
    scheduled_time = Column(DateTime(timezone=True))
    status = Column(String, default="UPCOMING")  # UPCOMING, DUE, TAKEN, MISSED
    taken_time = Column(DateTime(timezone=True))
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    
    medication_id = Column(Integer, ForeignKey("medications.id"))
    medication = relationship("Medication", back_populates="schedules")
