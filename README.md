```markdown
# Shorebird self-host server (persistent storage)

This server now persists metadata into PostgreSQL and writes artifact files to a configurable file store.

Required environment variables (or use docker-compose above):
- DATABASE_URL or DB_HOST/DB_PORT/DB_NAME/DB_USER/DB_PASS
- FILE_STORAGE_PATH (optional, default ./storage)
- ARTIFACT_BASE_URL (optional, default http://localhost:8080/storage)

Quick run (local Postgres):
1. Start Postgres (docker-compose up -d db) or run Postgres locally.
2. Set environment variables, for example:
   export DB_HOST=localhost
   export DB_PORT=5432
   export DB_NAME=shorebird
   export DB_USER=shorebird
   export DB_PASS=shorebird
   export FILE_STORAGE_PATH=./storage
   export ARTIFACT_BASE_URL=http://localhost:8080/storage
3. Run:
   dart pub get
   dart run bin/server.dart

The server will run migrations (CREATE TABLE IF NOT EXISTS) on startup.

Uploading artifacts:
- For local testing the server accepts:
  - POST /api/v1/apps/{appId}/releases/{releaseId}/artifacts with a JSON body:
    { "filename": "release.zip", "contentBase64": "<base64 content>" }
  - Or raw bytes in the POST body + query params ?platform=android&arch=aarch64

Notes:
- If you want true multipart form parsing (http.MultipartRequest from clients), add a multipart parser (e.g. shelf_multipart)
  and adapt the handler to extract file bytes from the multipart form and pass them to storage.createArtifactFromBytes.
- To use S3/MinIO instead of local disk, implement an S3-backed FileStore and swap it in FileStore.fromEnv.
```