from sqlalchemy import Column, Integer, String, DateTime, func
from ..database import Base

class User(Base):
    __tablename__ = "users"
    
    id = Column(Integer, primary_key=True, index=True)
    name = Column(String, nullable=False)
    email = Column(String, unique=True, index=True, nullable=False)
    password = Column(String, nullable=False)
    phone = Column(String)
    role = Column(String, default="caregiver")  # caregiver, admin
    created_at = Column(DateTime(timezone=True), server_default=func.now())
