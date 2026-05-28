from sqlalchemy import Column, Integer, String, Float, ForeignKey, DateTime, func
from sqlalchemy.orm import relationship
from ..database import Base

class GeofenceEvent(Base):
    __tablename__ = "geofence_events"
    
    id = Column(Integer, primary_key=True, index=True)
    event_type = Column(String, nullable=False)  # ENTER_ZONE, EXIT_ZONE
    latitude = Column(Float)
    longitude = Column(Float)
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    
    patient_id = Column(Integer, ForeignKey("patients.id"))
    zone_id = Column(Integer, ForeignKey("geofences.id"))
    
    patient = relationship("Patient", backref="geofence_events")
    zone = relationship("Geofence", backref="geofence_events")
