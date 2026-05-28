import asyncio
from sqlalchemy.orm import Session
from sqlalchemy import desc
from ..models.alert import Alert
from ..models.patient import Patient
from ..models.emergency_event import EmergencyEvent
from ..models.emergency_contact import EmergencyContact
from datetime import datetime

async def send_emergency_notification(patient_name: str, reason: str):
    """
    Placeholder for actual notification logic (Firebase, WebSockets, etc.)
    """
    print(f"🚨 EMERGENCY NOTIFICATION: {patient_name} - {reason}")

async def send_emergency_sms(patient_name: str, phone: str, contact_name: str, message: str):
    """
    Placeholder for automated emergency SMS logic (Twilio, etc.)
    """
    print(f"💬 EMERGENCY SMS for {patient_name} to {contact_name} ({phone}): {message}")

async def trigger_emergency_call(patient_name: str, phone: str, contact_name: str):
    """
    Placeholder for automated emergency call logic (Twilio, etc.)
    """
    print(f"📞 AUTOMATED EMERGENCY CALL for {patient_name} to {contact_name} ({phone})")

async def start_escalation_timer(emergency_event_id: int, db_factory):
    """
    Wait based on patient's emergency_delay. If still PENDING, escalate.
    """
    db: Session = db_factory()
    delay = 30
    try:
        event = db.query(EmergencyEvent).filter(EmergencyEvent.id == emergency_event_id).first()
        if event:
            patient = db.query(Patient).filter(Patient.id == event.patient_id).first()
            if patient and patient.emergency_delay:
                delay = patient.emergency_delay
    except Exception as e:
        print(f"❌ Error fetching delay: {e}")
    finally:
        db.close()

    print(f"⏱️ Escalation timer ({delay}s) started for Emergency Event {emergency_event_id}")
    await asyncio.sleep(delay)
    
    db: Session = db_factory()
    try:
        # Re-fetch event to get latest status
        event = db.query(EmergencyEvent).filter(EmergencyEvent.id == emergency_event_id).first()
        
        if event and event.emergency_status == "PENDING":
            event.emergency_status = "ESCALATED"
            db.commit()
            print(f"🔥 Emergency Event {emergency_event_id} ESCALATED! No response.")
            
            patient = db.query(Patient).filter(Patient.id == event.patient_id).first()
            if patient:
                # Fetch the associated alert to determine the reason
                alert = db.query(Alert).filter(Alert.id == event.alert_id).first()
                alert_type = alert.alert_type if alert else "GENERAL_EMERGENCY"
                
                contact = db.query(EmergencyContact).filter(
                    EmergencyContact.patient_id == patient.id
                ).order_by(EmergencyContact.priority.asc()).first()
                
                if contact:
                    event.emergency_contact_id = contact.id
                    db.commit()
                    
                    # Prepare message based on reason
                    if alert_type == "GEOFENCE_EXIT":
                        sms_message = f"URGENT: {patient.name} has left the safe zone. CareCircle has not received a confirmation from the caregiver. Please check on them immediately."
                    elif alert_type == "FALL_DETECTED":
                        sms_message = f"URGENT: CareCircle detected a fall for {patient.name}. No confirmation received. Please check immediately."
                    else:
                        sms_message = f"URGENT: CareCircle detected an emergency ({alert_type}) for {patient.name}. No confirmation received."

                    await trigger_emergency_call(patient.name, contact.phone_number, contact.name)
                    await send_emergency_sms(patient.name, contact.phone_number, contact.name, sms_message)
                else:
                    print(f"⚠️ No emergency contacts found for patient {patient.name}!")
                    await trigger_emergency_call(patient.name, "911-BACKUP", "Emergency Services")
    finally:
        db.close()
