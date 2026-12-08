





# analytics/services/workforce_ai.py

def generate_admin_insights(summary: dict) -> list[str]:
    """Generate simple, explainable insights from aggregated workforce metrics."""
    insights = []

    # Safely extract metrics, defaulting to 0 if missing or None
    attendance = summary.get("attendance_rate") or 0
    late_pct = summary.get("late_percentage") or 0
    absence = summary.get("absence_count") or 0
    scheduled = summary.get("scheduled_shifts") or 0
    compliance = summary.get("compliance_score") or 0

    # Overall attendance
    if attendance >= 92:
        insights.append("Overall attendance is excellent this month.")
    elif attendance >= 80:
        insights.append("Attendance is acceptable but monitor for improvements.")
    else:
        insights.append("Attendance is low—consider investigating root causes.")

    # Lateness
    if late_pct >= 25:
        insights.append("High lateness: more than 25% of attended shifts were late.")
    elif late_pct >= 10:
        insights.append("Notable lateness trend; consider punctuality interventions.")
    else:
        insights.append("Punctuality is strong across the workforce.")

    # Absence
    if scheduled and absence > (0.1 * scheduled):
        insights.append("Absence exceeds 10% of scheduled shifts — this is high.")

    # Compliance
    if compliance < 70:
        insights.append("Overall compliance is low (<70). Consider training or policy enforcement.")

    # Low performers
    low_performers = summary.get("low_performers") or []
    low_count = len(low_performers)
    if low_count:
        insights.append(f"{low_count} staff member(s) require attention for low compliance scores.")

    # Attendance trend compared to previous month
    prev = summary.get("previous_attendance_rate")
    if prev is not None:
        delta = round(attendance - prev, 2)
        if delta < -2:
            insights.append(f"Attendance dropped by {abs(delta)} percentage points compared to previous month.")
        elif delta > 2:
            insights.append(f"Attendance improved by {delta} percentage points compared to previous month.")

    return insights
