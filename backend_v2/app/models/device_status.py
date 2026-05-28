from sqlalchemy import Column, Integer, String, DateTime, func
from ..database import Base

class DeviceStatus(Base):
    __tablename__ = "device_statuses"
    
    id = Column(Integer, primary_key=True, index=True)
    device_id = Column(String, index=True)
    battery_level = Column(Integer)
    connection_status = Column(String)  # CONNECTED, DISCONNECTED, LOW_BATTERY
    last_sync_time = Column(DateTime(timezone=True))
    signal_strength = Column(String)
    firmware_version = Column(String)
    created_at = Column(DateTime(timezone=True), server_default=func.now())
