# redis_client.py
import redis.asyncio as redis

redis_client = redis.Redis(
    host="localhost",
    port=6379,
    db=0,
    decode_responses=True
)


# TTLs
CURRENT_MONTH_TTL = 60 * 60          # 1 hour
PAST_MONTH_TTL = 60 * 60 * 24 * 90   # 90 days