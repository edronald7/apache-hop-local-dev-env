# Cloud credentials

Drop cloud provider credentials here if your pipelines/workflows need them.
This whole folder is mounted **read-only** into both containers at `/credentials`
and is ignored by git (see `.gitignore`).

```
credentials/
├── oci/    # OCI config + key files
├── aws/    # AWS credentials / config
└── gcp/    # GCP service-account JSON
```

Reference them from Hop with the `/credentials/...` path, for example a GCP
service account: `/credentials/gcp/service-account.json`.
