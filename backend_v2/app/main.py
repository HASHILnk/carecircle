from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
import os
from .database import engine, Base
from .routers import auth_router, health_router, patient_router, device_router, medication_router, geofence_router, alert_router, emergency_router, report_router, appointment_router, analytics_router, ai_router, activity_router
from .models import activity
from .utils.medication_scheduler import run_medication_reminder_task
from .utils.device_utils import run_device_health_monitor
from .utils.ai_health_monitor import run_ai_health_monitor
from .utils.schema_check import validate_db_schema
import asyncio

# Initialize database
Base.metadata.create_all(bind=engine)

app = FastAPI(title="CareCircle API", version="2.0.0")

# Mount uploads directory to serve static files (reports)
if not os.path.exists("uploads"):
    os.makedirs("uploads")
app.mount("/uploads", StaticFiles(directory="uploads"), name="uploads")


@app.on_event("startup")
async def startup_event():
    validate_db_schema()
    asyncio.create_task(run_medication_reminder_task())
    asyncio.create_task(run_device_health_monitor())
    asyncio.create_task(run_ai_health_monitor())

# CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(auth_router.router)
app.include_router(health_router.router)
app.include_router(patient_router.router)
app.include_router(device_router.router)
app.include_router(medication_router.router)
app.include_router(geofence_router.router)
app.include_router(alert_router.router)
app.include_router(emergency_router.router)
app.include_router(report_router.router)
app.include_router(appointment_router.router)
app.include_router(analytics_router.router)
app.include_router(ai_router.router)
app.include_router(activity_router.router)

@app.get("/")
def read_root():
    return {"message": "Welcome to CareCircle API V2"}
