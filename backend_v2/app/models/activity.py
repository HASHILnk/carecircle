from sqlalchemy import Column, Integer, String, ForeignKey, DateTime, Float
from sqlalchemy.orm import relationship
from datetime import datetime
from ..database import Base

class ActivityExercise(Base):
    __tablename__ = "activity_exercises"
    
    id = Column(Integer, primary_key=True, index=True)
    patient_id = Column(Integer, ForeignKey("patients.id"))
    name = Column(String, index=True)
    type = Column(String)
    duration = Column(Integer)  # in minutes
    calories = Column(Integer)
    intensity = Column(String)  # Low, Medium, High
    timestamp = Column(DateTime, default=datetime.utcnow)

    patient = relationship("Patient", backref="exercises")

class ActivityWater(Base):
    __tablename__ = "activity_waters"
    
    id = Column(Integer, primary_key=True, index=True)
    patient_id = Column(Integer, ForeignKey("patients.id"))
    type = Column(String, default="Water")
    quantity = Column(Integer)  # in ml
    timestamp = Column(DateTime, default=datetime.utcnow)

    patient = relationship("Patient", backref="water_intakes")

class ActivitySleep(Base):
    __tablename__ = "activity_sleeps"
    
    id = Column(Integer, primary_key=True, index=True)
    patient_id = Column(Integer, ForeignKey("patients.id"))
    bedtime = Column(DateTime, nullable=False)
    wake_up = Column(DateTime, nullable=False)
    quality = Column(String)  # Poor, Fair, Good, Excellent
    created_at = Column(DateTime, default=datetime.utcnow)

    patient = relationship("Patient", backref="sleep_records")
