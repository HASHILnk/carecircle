from sqlalchemy import Column, Integer, String, Float, ForeignKey, DateTime, func
from ..database import Base

class AnalyticsSummary(Base):
    __tablename__ = "analytics_summaries"
    
    id = Column(Integer, primary_key=True, index=True)
    patient_id = Column(Integer, ForeignKey("patients.id"))
    metric_type = Column(String)  # HEART_RATE, TEMPERATURE, ACTIVITY
    average_value = Column(Float)
    max_value = Column(Float)
    min_value = Column(Float)
    trend_direction = Column(String)  # INCREASING, DECREASING, STABLE
    created_at = Column(DateTime(timezone=True), server_default=func.now())
