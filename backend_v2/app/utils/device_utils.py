import asyncio
from datetime import datetime, timedelta
from sqlalchemy.orm import Session
from ..database import SessionLocal
from ..models.device import Device
from ..models.alert import Alert

def calculate_battery_remaining(battery_level: int) -> str:
    """
    Mock calculation: 1% battery = 15 minutes of life in normal mode.
    """
    total_minutes = battery_level * 15
    hours = total_minutes // 60
    minutes = total_minutes % 60
    return f"{hours}h {minutes}m"

async def run_device_health_monitor():
    """
    Background task to monitor device connectivity and battery health.
    """
    print("📡 Device Health Monitor Started")
    while True:
        db: Session = SessionLocal()
        try:
            now = datetime.utcnow()
            
            # 1. Connection Check (Disconnected if > 5 mins)
            timeout = now - timedelta(minutes=5)
            inactive_devices = db.query(Device).filter(
                Device.status == "online",
                Device.last_sync < timeout
            ).all()
            
            for device in inactive_devices:
                device.status = "DISCONNECTED"
                db.commit()
                print(f"📡 Device {device.device_id} marked as DISCONNECTED")
            
            # 2. Battery Check (< 20% triggers LOW_BATTERY alert)
            low_battery_devices = db.query(Device).filter(
                Device.battery_level < 20
            ).all()
            
            for device in low_battery_devices:
                # Check if an active LOW_BATTERY alert already exists
                existing_alert = db.query(Alert).filter(
                    Alert.device_id == device.device_id,
                    Alert.alert_type == "LOW_BATTERY",
                    Alert.status == "PENDING"
                ).first()
                
                if not existing_alert:
                    new_alert = Alert(
                        patient_id=device.patient_id,
                        device_id=device.device_id,
                        alert_type="LOW_BATTERY",
                        alert_message=f"Device battery low: {device.battery_level}%",
                        status="PENDING"
                    )
                    db.add(new_alert)
                    db.commit()
                    print(f"🔋 LOW BATTERY Alert triggered for Device {device.device_id}")
                    
        except Exception as e:
            print(f"❌ Error in device health monitor: {e}")
        finally:
            db.close()
            
        await asyncio.sleep(300)  # Check every 5 minutes
