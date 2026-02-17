# Upload Handling

Uploads are disk-backed to avoid RAM spikes:

- API upload interceptors write temporary files to `UPLOAD_TMP_DIR` (default: `/tmp/personal-cloud-uploads`).
- Controllers always call temp-file cleanup in `finally`, including error paths.
- Services accept both `file.path` (disk-backed multer) and legacy `file.buffer` payloads for compatibility.
- Existing size limits (`FILES_MAX_UPLOAD_BYTES`) still apply through Multer limits.

This keeps large uploads stable under concurrency while preserving current API routes.
