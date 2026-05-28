import json
from app.database import SessionLocal
from app.models.health_data import HealthData
from app.schemas.health_schema import HealthDataResponse

def test_response():
    db = SessionLocal()
    latest = db.query(HealthData).filter(HealthData.patient_id == 1).order_by(HealthData.created_at.desc()).first()
    if latest:
        # Pydantic validation
        resp = HealthDataResponse.from_orm(latest)
        print(resp.json())
        
if __name__ == "__main__":
    test_response()
