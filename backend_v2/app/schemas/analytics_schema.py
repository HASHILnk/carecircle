from pydantic import BaseModel
from typing import List, Optional, Dict
from datetime import datetime, date

class TrendDataPoint(BaseModel):
    label: str  # e.g., "Mon", "Tue"
    value: float

class HeartRateAnalytics(BaseModel):
    average_hr: float
    max_hr: float
    min_hr: float
    weekly_trend: List[TrendDataPoint]
    trend_direction: str

class TemperatureAnalytics(BaseModel):
    current_temp: float
    highest_temp: float
    lowest_temp: float
    weekly_trend: List[TrendDataPoint]
    trend_direction: str

class ActivityAnalytics(BaseModel):
    total_steps: int
    active_minutes: int
    calories_burned: float
    daily_distribution: Dict[str, float]  # e.g., {"sleep": 8.5, "exercise": 1.0, ...}
