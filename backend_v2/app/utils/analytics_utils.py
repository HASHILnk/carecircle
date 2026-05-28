from sqlalchemy.orm import Session
from sqlalchemy import func, desc
from datetime import datetime, timedelta, date
from ..models.health_data import HealthData
from ..schemas.analytics_schema import TrendDataPoint, HeartRateAnalytics, TemperatureAnalytics, ActivityAnalytics

def get_trend_direction(current: float, previous: float) -> str:
    if not previous or abs(current - previous) < 0.1:
        return "STABLE"
    return "INCREASING" if current > previous else "DECREASING"

def calculate_hr_analytics(db: Session, patient_id: int, time_range: str = "week") -> HeartRateAnalytics:
    days = 7 if time_range == "week" else (30 if time_range == "month" else 1)
    start_date = datetime.utcnow() - timedelta(days=days)
    
    # 1. Aggregates
    res = db.query(
        func.avg(HealthData.heart_rate).label("avg"),
        func.max(HealthData.heart_rate).label("max"),
        func.min(HealthData.heart_rate).label("min")
    ).filter(HealthData.patient_id == patient_id, HealthData.created_at >= start_date).first()
    
    # 2. Daily Trends
    trends = []
    for i in range(days):
        day = (datetime.utcnow() - timedelta(days=days-1-i)).date()
        avg_val = db.query(func.avg(HealthData.heart_rate)).filter(
            HealthData.patient_id == patient_id,
            func.date(HealthData.created_at) == day
        ).scalar() or 0.0
        trends.append(TrendDataPoint(label=day.strftime("%a"), value=round(avg_val, 1)))
        
    # Trend Detection (Current week vs Previous week)
    prev_start = start_date - timedelta(days=days)
    prev_avg = db.query(func.avg(HealthData.heart_rate)).filter(
        HealthData.patient_id == patient_id,
        HealthData.created_at >= prev_start,
        HealthData.created_at < start_date
    ).scalar() or 0.0
    
    return HeartRateAnalytics(
        average_hr=round(res.avg or 0.0, 1),
        max_hr=res.max or 0.0,
        min_hr=res.min or 0.0,
        weekly_trend=trends,
        trend_direction=get_trend_direction(res.avg or 0.0, prev_avg)
    )

def calculate_temp_analytics(db: Session, patient_id: int, time_range: str = "week") -> TemperatureAnalytics:
    days = 7 if time_range == "week" else (30 if time_range == "month" else 1)
    start_date = datetime.utcnow() - timedelta(days=days)
    
    latest = db.query(HealthData).filter(HealthData.patient_id == patient_id).order_by(desc(HealthData.created_at)).first()
    
    res = db.query(
        func.max(HealthData.body_temperature).label("max"),
        func.min(HealthData.body_temperature).label("min"),
        func.avg(HealthData.body_temperature).label("avg") # for trend
    ).filter(HealthData.patient_id == patient_id, HealthData.created_at >= start_date).first()
    
    trends = []
    for i in range(days):
        day = (datetime.utcnow() - timedelta(days=days-1-i)).date()
        avg_val = db.query(func.avg(HealthData.body_temperature)).filter(
            HealthData.patient_id == patient_id,
            func.date(HealthData.created_at) == day
        ).scalar() or 0.0
        trends.append(TrendDataPoint(label=day.strftime("%a"), value=round(avg_val, 2)))
        
    prev_avg = db.query(func.avg(HealthData.body_temperature)).filter(
        HealthData.patient_id == patient_id,
        HealthData.created_at >= (start_date - timedelta(days=days)),
        HealthData.created_at < start_date
    ).scalar() or 0.0
    
    return TemperatureAnalytics(
        current_temp=latest.body_temperature if latest else 0.0,
        highest_temp=res.max or 0.0,
        lowest_temp=res.min or 0.0,
        weekly_trend=trends,
        trend_direction=get_trend_direction(res.avg or 0.0, prev_avg)
    )

def calculate_activity_analytics(db: Session, patient_id: int) -> ActivityAnalytics:
    # Aggregating mocked activity for now as health packets don't have cumulative steps yet
    # In real app, we'd sum steps from HealthData
    return ActivityAnalytics(
        total_steps=5420,
        active_minutes=45,
        calories_burned=320.5,
        daily_distribution={
            "sleep": 8.0,
            "exercise": 0.75,
            "work": 4.5,
            "leisure": 2.75
        }
    )
