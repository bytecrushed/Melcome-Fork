# Backend processes

The API container's default command starts Uvicorn only. Run a separate, continuously
available Celery worker using the same application image and the same database,
broker, and Firebase credentials:

```sh
celery -A celery_app.celery worker --loglevel=INFO
```

Configure `CELERY_BROKER_URL` identically for the API and worker. The worker also
needs the API's database environment and Firebase service-account credentials.
Set `GOOGLE_APPLICATION_CREDENTIALS` to the credentials file path if it is not
mounted beside `firebase_client.py`.

In-app notifications are saved by the API before push delivery is queued, so
they remain available in the notification feed even when the worker is offline.
Push notifications require a worker connected to the configured broker.
