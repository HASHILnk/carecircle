import asyncio
from datetime import datetime, timedelta, timezone
from sqlalchemy.orm import Session
from ..database import SessionLocal
from ..models.health_data import HealthData
from ..models.health_risk import HealthRiskEvent
from ..models.patient import Patient

async def run_ai_health_monitor():
    while True:
        await asyncio.sleep(10)
        db = SessionLocal()
        try:
            patients = db.query(Patient).all()
            for patient in patients:
                await analyze_patient_health(db, patient.id)
        except Exception as e:
            print(f"AI Monitor Error: {e}")
        finally:
            db.close()

async def analyze_patient_health(db: Session, patient_id: int):
    # Fetch recent data (last 24 hours)
    now = datetime.now(timezone.utc)
    recent_data = db.query(HealthData).filter(
        HealthData.patient_id == patient_id,
        HealthData.created_at >= (now - timedelta(hours=24)).replace(tzinfo=None)
    ).order_by(HealthData.created_at.desc()).all()

    if not recent_data:
        return

    latest = recent_data[0]

    # 1. High Heart Rate (> 120)
    if latest.heart_rate and latest.heart_rate > 120:
        _create_risk(db, patient_id, "HIGH_HEART_RATE", "CRITICAL", f"Patient heart rate is critically high: {latest.heart_rate} BPM")

    # 2. Low Heart Rate (< 50)
    if latest.heart_rate and latest.heart_rate < 50:
        _create_risk(db, patient_id, "LOW_HEART_RATE", "HIGH", f"Patient heart rate is low: {latest.heart_rate} BPM")

    # 3. Fever Detection (>= 38)
    if latest.body_temperature and latest.body_temperature >= 38:
        _create_risk(db, patient_id, "FEVER_DETECTED", "MEDIUM", f"Abnormal body temperature detected: {latest.body_temperature}°C")

    # 4. Low Oxygen (< 92)
    if latest.blood_oxygen and latest.blood_oxygen < 92:
        _create_risk(db, patient_id, "LOW_OXYGEN", "CRITICAL", f"Critical blood oxygen level: {latest.blood_oxygen}%")

    # 5. High Fall Risk (Multiple falls in 1 hour)
    one_hour_ago = now - timedelta(hours=1)
    # Ensure naive comparison
    recent_falls = [d for d in recent_data if d.created_at.replace(tzinfo=None) >= one_hour_ago.replace(tzinfo=None) and d.fall_detected]
    if len(recent_falls) >= 2:
        _create_risk(db, patient_id, "HIGH_FALL_RISK", "HIGH", f"Multiple falls ({len(recent_falls)}) detected in the last hour.")

    # 6. Low Activity (Low steps for 6 hours)
    six_hours_ago = now - timedelta(hours=6)
    # Ensure naive comparison
    six_hour_data = [d for d in recent_data if d.created_at.replace(tzinfo=None) >= six_hours_ago.replace(tzinfo=None)]
    total_steps = sum([d.step_count for d in six_hour_data if d.step_count])
    if len(six_hour_data) > 0 and total_steps < 50: # Very low threshold for demo
        _create_risk(db, patient_id, "LOW_ACTIVITY", "LOW", "Patient activity levels are unusually low for the past 6 hours.")

def _create_risk(db: Session, patient_id: int, risk_type: str, severity: str, message: str):
    # Check if an active risk of this type already exists
    existing = db.query(HealthRiskEvent).filter(
        HealthRiskEvent.patient_id == patient_id,
        HealthRiskEvent.risk_type == risk_type,
        HealthRiskEvent.resolved == False
    ).first()

    if not existing:
        new_risk = HealthRiskEvent(
            patient_id=patient_id,
            risk_type=risk_type,
            severity=severity,
            message=message
        )
        db.add(new_risk)
        db.commit()
