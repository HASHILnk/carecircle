from sqlalchemy import Column, Integer, String, ForeignKey, DateTime, func
from sqlalchemy.orm import relationship
from ..database import Base

class Report(Base):
    __tablename__ = "reports"
    
    id = Column(Integer, primary_key=True, index=True)
    report_title = Column(String, nullable=False)
    report_type = Column(String, default="OTHER")  # LAB_RESULTS, IMAGING, PRESCRIPTION, CONSULTATION, VACCINATION, GENERATED
    healthcare_provider = Column(String)
    category = Column(String)
    file_path = Column(String)
    summary = Column(String)
    status = Column(String, default="PENDING")  # NORMAL, ABNORMAL, PENDING
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    
    patient_id = Column(Integer, ForeignKey("patients.id"))
    
    patient = relationship("Patient", backref="reports")
