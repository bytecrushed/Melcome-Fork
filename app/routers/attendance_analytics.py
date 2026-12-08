# services/attendance_analytics.py

from datetime import datetime, timedelta
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func
from models import Attendance, ShiftAssignment, Shift, User
from redis_client import redis_client

from redis_client import redis_client, CURRENT_MONTH_TTL, PAST_MONTH_TTL
from .workforce_ai import generate_admin_insights

import json



GRACE_MINUTES = 10
PAST_MONTH_TTL = 90 * 24 * 60 * 60     # 90 days
CURRENT_MONTH_TTL = 3600              # 1 hour


async def get_staff_monthly_analytics(user_id: int, year: int, month: int, db: AsyncSession):

    redis_key = f"staff:{user_id}:analytics:{year}-{month}"
    cached = await redis_client.get(redis_key)
    if cached:
        return eval(cached)

    # 1. Define month range
    start_date = datetime(year, month, 1)
    end_date = datetime(year + (month == 12), (month % 12) + 1, 1)

    # 2. Fetch scheduled shift assignments for this user
    q_shifts = (
        select(ShiftAssignment.id)
        .join(Shift, Shift.id == ShiftAssignment.shift_id)
        .where(
            ShiftAssignment.user_id == user_id,
            Shift.start >= start_date,
            Shift.start < end_date
        )
    )

    # FIX: correct async SQLAlchemy usage
    result = await db.execute(q_shifts)
    scheduled_shift_ids = [row[0] for row in result.all()]
    total_scheduled = len(scheduled_shift_ids)

    if total_scheduled == 0:
        analytics = {
            "attendance_rate": 0,
            "absence_count": 0,
            "late_count": 0,
            "compliance_score": 0,
            "total_scheduled": 0,
            "total_attended": 0,
            "period": f"{year}-{month:02d}",
        }
        return analytics

    # 3. Fetch attendance records
    result = await db.execute(
        select(Attendance).where(Attendance.assign_id.in_(scheduled_shift_ids))
    )
    attendance_rows = result.scalars().all()

    total_attended = len([a for a in attendance_rows if a.clock_in_time])
    absence_count = total_scheduled - total_attended

    # 4. Late Count — optimized (no N+1 queries)
    late_count = 0

    # Preload all assignments in a single query
    result = await db.execute(
        select(ShiftAssignment).where(ShiftAssignment.id.in_(scheduled_shift_ids))
    )
    assignments_by_id = {a.id: a for a in result.scalars().all()}

    # Preload all shifts in a single query
    shift_ids = list({a.shift_id for a in assignments_by_id.values()})
    result = await db.execute(select(Shift).where(Shift.id.in_(shift_ids)))
    shifts_by_id = {s.id: s for s in result.scalars().all()}

    # Calculate late count
    for a in attendance_rows:
        if not a.clock_in_time:
            continue

        assign = assignments_by_id[a.assign_id]
        shift = shifts_by_id[assign.shift_id]
        scheduled_start = shift.start

        if a.clock_in_time > scheduled_start + timedelta(minutes=GRACE_MINUTES):
            late_count += 1

    # 5. Metrics
    attendance_rate = round((total_attended / total_scheduled) * 100, 2)

    compliance_score = round(
        (attendance_rate * 0.7) + ((100 - (late_count * 5)) * 0.3),
        2,
    )

    analytics = {
        "attendance_rate": attendance_rate,
        "absence_count": absence_count,
        "late_count": late_count,
        "compliance_score": max(compliance_score, 0),
        "total_scheduled": total_scheduled,
        "total_attended": total_attended,
        "period": f"{year}-{month:02d}",
    }

    # Cache (current month = 1hr, past = 90 days)
    now = datetime.utcnow()
    ttl = CURRENT_MONTH_TTL if (year == now.year and month == now.month) else PAST_MONTH_TTL

    await redis_client.set(redis_key, str(analytics), ex=ttl)

    return analytics





GRACE_MINUTES = 10

async def get_admin_monthly_workforce(db: AsyncSession, year: int, month: int) -> dict:
    """
    Return aggregated workforce metrics for the given month.
    Caching handled by caller.
    """

    # define range (start inclusive, end exclusive)
    start_date = datetime(year, month, 1)
    if month == 12:
        end_date = datetime(year + 1, 1, 1)
    else:
        end_date = datetime(year, month + 1, 1)

    # Query: get all assignments within period (assignment -> shift -> user)
    q_assignments = (
        select(
            ShiftAssignment.id,
            ShiftAssignment.user_id,
            Shift.id.label("shift_id"),
            Shift.start.label("shift_start"),
        )
        .join(Shift, Shift.id == ShiftAssignment.shift_id)
        .where(Shift.start >= start_date, Shift.start < end_date)
    )
    res = await db.execute(q_assignments)
    assignment_rows = res.all()
    assignment_ids = [r[0] for r in assignment_rows]

    total_shifts = len(assignment_ids)
    total_staff = len({r[1] for r in assignment_rows})

    if total_shifts == 0:
        return {
            "year": year,
            "month": month,
            "total_staff": 0,
            "scheduled_shifts": 0,
            "attendance_rate": 0,
            "late_percentage": 0,
            "absence_count": 0,
            "compliance_score": 0,
            "top_performers": [],
            "low_performers": [],
            "insights": [],
        }

    # Query: attendance rows joined to their assignment and shift start
    q_att = (
        select(
            Attendance.id,
            Attendance.assign_id,
            Attendance.user_id,
            Attendance.clock_in_time,
            Attendance.status,
        )
        .where(Attendance.assign_id.in_(assignment_ids))
    )
    res = await db.execute(q_att)
    attendance_rows = res.fetchall()  # list of Row tuples

    # Build maps for quick lookup: assignment_id -> shift_start & user_id
    assign_map = {r[0]: {"user_id": r[1], "shift_start": r[3]} for r in assignment_rows}
    # Wait — assignment_rows structure: each row is (ShiftAssignment.id, ShiftAssignment.user_id, shift_id, shift_start)
    # Let's rebuild assign_map properly:
    assign_map = {}
    for row in assignment_rows:
        assign_id = row[0]
        user_id = row[1]
        shift_start = row[3]
        assign_map[assign_id] = {"user_id": user_id, "shift_start": shift_start}

    # Stats accumulators
    total_attended = 0
    late_count = 0
    cancelled_count = 0

    # per-user stats
    per_user = {}  # user_id -> {"total": int, "attended": int, "late": int}

    for row in attendance_rows:
        a_id, assign_id, user_id, clock_in_time, status = row
        # Make sure assignment exists (safety)
        meta = assign_map.get(assign_id)
        if meta is None:
            continue
        # initialize per-user
        stats = per_user.setdefault(user_id, {"total": 0, "attended": 0, "late": 0})
        stats["total"] += 1

        if status == "cancelled":
            cancelled_count += 1
            # cancelled counts as absence; do not count as attended
            continue

        if clock_in_time:
            stats["attended"] += 1
            total_attended += 1
            shift_start = meta["shift_start"]
            if clock_in_time > (shift_start + timedelta(minutes=GRACE_MINUTES)):
                stats["late"] += 1
                late_count += 1
        else:
            # no clock-in → absence
            pass

    # Compute aggregated metrics
    attendance_rate = round((total_attended / total_shifts) * 100, 2)
    late_percentage = round((late_count / total_attended) * 100, 2) if total_attended else 0
    absence_count = cancelled_count + (total_shifts - total_attended - cancelled_count)

    # Compliance score: company-level
    # We use the same weighted model: attendance major, lateness minor
    #compliance_score = round((attendance_rate * 0.7) + ((100 - late_percentage) * 0.3), 2)

    compliance_score = compute_compliance_score(total_shifts, total_attended, late_count)

    # Per-user compliance ranking
    ranked = []
    for uid, s in per_user.items():
        ind_att_rate = (s["attended"] / s["total"]) * 100 if s["total"] else 0
        ind_late_pct = (s["late"] / s["attended"]) * 100 if s["attended"] else 0
        ind_compliance = round((ind_att_rate * 0.7) + ((100 - ind_late_pct) * 0.3), 2)
        ranked.append({"user_id": uid, "total": s["total"], "attended": s["attended"], "late": s["late"], "compliance": ind_compliance})

    top_performers = sorted(ranked, key=lambda x: x["compliance"], reverse=True)[:10]
    low_performers = sorted(ranked, key=lambda x: x["compliance"])[:10]

    # Optionally fetch user names for top/low performers
    user_ids = [p["user_id"] for p in top_performers + low_performers]
    user_map = {}
    if user_ids:
        q_users = select(User.id, User.first_name, User.last_name).where(User.id.in_(user_ids))
        r = await db.execute(q_users)
        for uid, first, last in r.all():
            user_map[uid] = {"first_name": first, "last_name": last}

    def attach_names(lst):
        for p in lst:
            uid = p["user_id"]
            nm = user_map.get(uid)
            p["name"] = f"{nm['first_name']} {nm['last_name']}" if nm else None
        return lst

    top_performers = attach_names(top_performers)
    low_performers = attach_names(low_performers)

    # Previous month attendance rate for trend (simple)
    prev_year = year
    prev_month = month - 1
    if prev_month == 0:
        prev_month = 12
        prev_year -= 1

    # compute previous attendance rate quickly (only if data exists)
    cache_prev_q = (
        select(func.count(ShiftAssignment.id).label("total"))
        .join(Shift, Shift.id == ShiftAssignment.shift_id)
        .where(Shift.start >= datetime(prev_year, prev_month, 1),
               Shift.start < (datetime(prev_year, prev_month + 1, 1) if prev_month < 12 else datetime(prev_year + 1, 1, 1)))
    )
    prev_total = (await db.execute(cache_prev_q)).scalar_one_or_none() or 0

    # (light-weight): compute prev attended similarly - for speed skip if zero
    previous_attendance_rate = None
    if prev_total:
        prev_att_q = (
            select(func.count(Attendance.id).label("attended"))
            .join(ShiftAssignment, ShiftAssignment.id == Attendance.assign_id)
            .join(Shift, Shift.id == ShiftAssignment.shift_id)
            .where(Shift.start >= datetime(prev_year, prev_month, 1),
                   Shift.start < (datetime(prev_year, prev_month + 1, 1) if prev_month < 12 else datetime(prev_year + 1, 1, 1)),
                   Attendance.clock_in_time != None)
        )
        prev_attended = (await db.execute(prev_att_q)).scalar_one_or_none() or 0
        previous_attendance_rate = round((prev_attended / prev_total) * 100, 2) if prev_total else None

    response = {
        "year": year,
        "month": month,
        "total_staff": total_staff,
        "scheduled_shifts": total_shifts,
        "attendance_rate": attendance_rate,
        "late_percentage": late_percentage,
        "absence_count": absence_count,
        "compliance_score": compliance_score,
        "top_performers": top_performers,
        "low_performers": low_performers,
        "previous_attendance_rate": previous_attendance_rate,
    }

    # Attach insights
    response["insights"] = generate_admin_insights(response)

    return response






def compute_compliance_score(scheduled_shifts: int, attended_shifts: int, late_count: int) -> float:
    if scheduled_shifts == 0:
        return 0.0

    # Rates
    attendance_rate = (attended_shifts / scheduled_shifts) * 100
    absence_rate = 100 - attendance_rate
    lateness_rate = (late_count / scheduled_shifts) * 100 if scheduled_shifts else 0

    # UK-standard weighted compliance score
    compliance_score = (
        (attendance_rate * 0.60) +
        ((100 - absence_rate) * 0.25) +
        ((100 - lateness_rate) * 0.15)
    )

    # If the staff attended *zero shifts*, compliance must be zero
    if attendance_rate == 0:
        return 0.0

    return round(compliance_score, 2)





