from sqlalchemy.orm import Session
from sqlalchemy import func
from datetime import datetime, timedelta
from ..models.health_data import HealthData
from ..models.medication import MedicationSchedule, Medication
from ..utils.medication_utils import calculate_adherence

def generate_health_summary(db: Session, patient_id: int):
    """
    Generate a summary of the patient's health data for the past 7 days.
    """
    one_week_ago = datetime.utcnow() - timedelta(days=7)
    
    # 1. Vital Signs Averages
    vitals = db.query(
        func.avg(HealthData.heart_rate).label("avg_hr"),
        func.avg(HealthData.blood_oxygen).label("avg_o2"),
        func.avg(HealthData.body_temperature).label("avg_temp")
    ).filter(
        HealthData.patient_id == patient_id,
        HealthData.created_at >= one_week_ago
    ).first()
    
    # 2. Medication Adherence
    adherence_data = calculate_adherence(db, patient_id)
    
    # 3. Format Summary
    summary = f"Weekly Health Summary ({one_week_ago.date()} to {datetime.utcnow().date()})\n"
    summary += f"- Average Heart Rate: {round(vitals.avg_hr, 1) if vitals.avg_hr else 'N/A'} bpm\n"
    summary += f"- Average Blood Oxygen: {round(vitals.avg_o2, 1) if vitals.avg_o2 else 'N/A'}%\n"
    summary += f"- Average Body Temperature: {round(vitals.avg_temp, 1) if vitals.avg_temp else 'N/A'}°C\n"
    summary += f"- Medication Adherence: {adherence_data['percentage']}% ({adherence_data['taken']}/{adherence_data['total']} doses taken)\n"
    
    # Detect Abnormalities
    abnormalities = []
    if vitals.avg_hr and (vitals.avg_hr > 100 or vitals.avg_hr < 50): abnormalities.append("Heart Rate")
    if vitals.avg_o2 and vitals.avg_o2 < 92: abnormalities.append("Blood Oxygen")
    
    status = "ABNORMAL" if abnormalities else "NORMAL"
    if abnormalities:
        summary += f"\n⚠️ Abnormal trends detected in: {', '.join(abnormalities)}"
    
    return summary, status
