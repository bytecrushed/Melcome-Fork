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

Without a worker connected to the configured broker, notification jobs remain
queued and are not written to the in-app notifications table.
