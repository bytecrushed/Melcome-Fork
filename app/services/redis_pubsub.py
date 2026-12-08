import redis.asyncio as redis
import json


REDIS_URL = "redis://localhost:6379"
CHANNEL = "admin_notifications"

redis_client = redis.from_url(
    REDIS_URL,
    decode_responses=True
)


async def publish_admin_notification(data: dict):
    result = await redis_client.publish(CHANNEL,json.dumps(data))
    return result