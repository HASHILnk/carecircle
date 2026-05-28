from sqlalchemy import Column, Integer, String, ForeignKey, Date, Time, DateTime, func
from sqlalchemy.orm import relationship
from ..database import Base

class Appointment(Base):
    __tablename__ = "appointments"
    
    id = Column(Integer, primary_key=True, index=True)
    doctor_name = Column(String, nullable=False)
    doctor_specialty = Column(String)
    appointment_date = Column(Date)
    appointment_time = Column(Time)
    location = Column(String)
    consultation_type = Column(String)  # IN_PERSON, VIRTUAL
    meeting_link = Column(String)
    status = Column(String, default="UPCOMING")  # UPCOMING, COMPLETED, CANCELLED, RESCHEDULED
    notes = Column(String)
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    
    patient_id = Column(Integer, ForeignKey("patients.id"))
    
    patient = relationship("Patient", backref="appointments")
