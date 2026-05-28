from fastapi import APIRouter, Depends, HTTPException, UploadFile, File, Form
from fastapi.responses import FileResponse
from sqlalchemy.orm import Session
from typing import List, Optional
import os
import shutil
from datetime import datetime
from ..database import get_db
from ..models.report import Report
from ..schemas.report_schema import ReportResponse, ReportShareRequest
from ..utils.report_utils import generate_health_summary

router = APIRouter(prefix="/api/reports", tags=["reports"])

UPLOAD_DIR = "uploads/reports"

@router.post("/upload", response_model=ReportResponse)
async def upload_report(
    patient_id: int = Form(...),
    report_title: str = Form(...),
    report_type: str = Form("OTHER"),
    healthcare_provider: Optional[str] = Form(None),
    category: Optional[str] = Form(None),
    file: UploadFile = File(...),
    db: Session = Depends(get_db)
):
    # Ensure directory exists
    if not os.path.exists(UPLOAD_DIR):
        os.makedirs(UPLOAD_DIR)
        
    file_extension = os.path.splitext(file.filename)[1]
    file_name = f"{patient_id}_{datetime.now().strftime('%Y%m%d%H%M%S')}{file_extension}"
    file_path = os.path.join(UPLOAD_DIR, file_name)
    
    with open(file_path, "wb") as buffer:
        shutil.copyfileobj(file.file, buffer)
        
    new_report = Report(
        patient_id=patient_id,
        report_title=report_title,
        report_type=report_type,
        healthcare_provider=healthcare_provider,
        category=category,
        file_path=file_path,
        status="PENDING"
    )
    db.add(new_report)
    db.commit()
    db.refresh(new_report)
    return new_report

@router.get("/{patient_id}", response_model=List[ReportResponse])
def get_patient_reports(patient_id: int, db: Session = Depends(get_db)):
    reports = db.query(Report).filter(Report.patient_id == patient_id).order_by(Report.created_at.desc()).all()
    return reports

@router.post("/generate/{patient_id}", response_model=ReportResponse)
def generate_report(patient_id: int, db: Session = Depends(get_db)):
    summary, status = generate_health_summary(db, patient_id)
    
    new_report = Report(
        patient_id=patient_id,
        report_title=f"Automated Summary - {datetime.now().strftime('%Y-%m-%d')}",
        report_type="GENERATED",
        summary=summary,
        status=status
    )
    db.add(new_report)
    db.commit()
    db.refresh(new_report)
    return new_report

@router.get("/search", response_model=List[ReportResponse])
def search_reports(
    patient_id: int,
    report_type: Optional[str] = None,
    db: Session = Depends(get_db)
):
    query = db.query(Report).filter(Report.patient_id == patient_id)
    if report_type:
        query = query.filter(Report.report_type == report_type)
    return query.order_by(Report.created_at.desc()).all()

@router.get("/download/{report_id}")
def download_report(report_id: int, db: Session = Depends(get_db)):
    report = db.query(Report).filter(Report.id == report_id).first()
    if not report or not report.file_path:
        raise HTTPException(status_code=404, detail="Report file not found")
    
    if not os.path.exists(report.file_path):
        raise HTTPException(status_code=404, detail="File missing on server")
        
    return FileResponse(report.file_path, filename=report.report_title)

@router.post("/share")
def share_report(share_req: ReportShareRequest, db: Session = Depends(get_db)):
    report = db.query(Report).filter(Report.id == share_req.report_id).first()
    if not report:
        raise HTTPException(status_code=404, detail="Report not found")
        
    # Placeholder for email logic
    print(f"📧 SHARING REPORT: {report.report_title} with {share_req.recipient_email}")
    return {"message": f"Report shared successfully with {share_req.recipient_email}"}
