from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from datetime import timedelta
from ..database import get_db
from ..models.user import User
from ..models.patient import Patient
from ..schemas.user_schema import UserCreate, UserResponse, Token, UserLogin
from ..utils.security import get_password_hash, verify_password, create_access_token, get_current_user_email
from ..config import settings

router = APIRouter(prefix="/api/auth", tags=["auth"])

@router.post("/register", response_model=UserResponse)
def register(user: UserCreate, db: Session = Depends(get_db)):
    db_user = db.query(User).filter(User.email == user.email).first()
    if db_user:
        raise HTTPException(status_code=400, detail="Email already registered")
    
    hashed_password = get_password_hash(user.password)
    # Use full_name if name is not provided (standardizing for frontend)
    display_name = user.full_name if user.full_name else user.name
    phone = user.phone_number if user.phone_number else user.phone
    
    new_user = User(
        name=display_name,
        email=user.email,
        password=hashed_password,
        phone=phone,
        role=user.role
    )
    db.add(new_user)
    db.commit()
    db.refresh(new_user)

    # Automatically create patient record if data is included in registration
    if user.patient_name:
        new_patient = Patient(
            name=user.patient_name,
            age=user.patient_age,
            gender=user.patient_gender,
            medical_conditions=user.medical_condition,
            caregiver_id=new_user.id
        )
        db.add(new_patient)
        db.commit()
    
    return new_user

@router.post("/login", response_model=Token)
def login(user_data: UserLogin, db: Session = Depends(get_db)):
    user = db.query(User).filter(User.email == user_data.email).first()
    if not user or not verify_password(user_data.password, user.password):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Incorrect email or password",
            headers={"WWW-Authenticate": "Bearer"},
        )
    
    access_token = create_access_token(data={"sub": user.email})
    
    # Get associated patient name
    patient = db.query(Patient).filter(Patient.caregiver_id == user.id).first()
    patient_name = patient.name if patient else "Patient"
    
    return {
        "access_token": access_token, 
        "token_type": "bearer",
        "user_id": user.id,
        "name": user.name,
        "patient_name": patient_name,
        "patient_id": patient.id if patient else 1
    }


@router.get("/me")
def get_current_user_profile(email: str = Depends(get_current_user_email), db: Session = Depends(get_db)):
    user = db.query(User).filter(User.email == email).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    
    patient = db.query(Patient).filter(Patient.caregiver_id == user.id).first()
    patient_name = patient.name if patient else "Patient"
    
    return {
        "id": user.id,
        "name": user.name,
        "email": user.email,
        "phone": user.phone,
        "patient_name": patient_name,
        "patient_id": patient.id if patient else 1
    }
