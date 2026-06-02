# PAIDF Lean Kubernetes Chart

This chart is the lean, OSMO-free deployment path for Physical AI Data Factory
workflows. It intentionally avoids a custom Kubernetes controller. Argo
Workflows is the workflow engine and UI; Kubernetes Secrets, PVCs, and an
S3-compatible artifact repository replace OSMO credentials and URL mounts.

## What this chart installs

- Optional Argo Workflows dependency (`argoWorkflows.enabled=true` by default).
- Optional MinIO dependency for single-cluster demos (`minio.enabled=false` by
  default; production should usually use external object storage).
- Argo artifact repository ConfigMap.
- Kubernetes Secrets for Hugging Face, endpoint API keys, and object storage
  when requested.
- A reusable model-cache PVC.
- VDA WorkflowTemplates:
  - `paidf-vda-model-cache`
  - `paidf-vda-auto-labeling`
  - `paidf-vda-augmentation-and-al`

DIG values and image references are present so the same chart can host DIG
WorkflowTemplates as they are ported from the existing OSMO YAMLs.

## Install with external S3-compatible storage

```bash
helm dependency update charts/paidf-lean
helm install paidf charts/paidf-lean \
  -n paidf --create-namespace \
  --set artifactRepository.endpoint=s3.us-west-2.amazonaws.com \
  --set artifactRepository.bucket=paidf-artifacts \
  --set artifactRepository.createSecret=true \
  --set artifactRepository.accessKey="$AWS_ACCESS_KEY_ID" \
  --set artifactRepository.secretKey="$AWS_SECRET_ACCESS_KEY" \
  --set secrets.hfToken.create=true \
  --set secrets.hfToken.value="$HF_TOKEN"
```

## Install with bundled MinIO for a demo cluster

```bash
helm dependency update charts/paidf-lean
helm install paidf charts/paidf-lean \
  -n paidf --create-namespace \
  --set minio.enabled=true \
  --set artifactRepository.mode=minio \
  --set artifactRepository.bucket=paidf-artifacts \
  --set secrets.hfToken.create=true \
  --set secrets.hfToken.value="$HF_TOKEN"
```

The bundled MinIO mode creates the object-store Secret from
`minio.auth.rootUser` and `minio.auth.rootPassword`.

## Populate the VDA model cache

Run once per namespace/model-cache PVC:

```bash
argo submit -n paidf --from workflowtemplate/paidf-vda-model-cache --watch
```

## Prepare VDA input artifacts

Upload:

1. One input video object.
2. One config bundle object containing:

```text
workflow_config.yaml
augmentation/augmentation.yaml
augmentation/prompts/template_generation_system_prompt.md
augmentation/prompts/prompt_polishing_system_prompt.md
auto_labeling/auto_labeling_config.yaml
auto_labeling/question_bank.json
auto_labeling/prompts/event_analysis.md
```

The config bundle should be an Argo-compatible artifact archive such as a `.tgz`
of that directory tree.

## Submit augmentation + auto-labeling

```bash
argo submit -n paidf \
  --from workflowtemplate/paidf-vda-augmentation-and-al \
  -p video-key=datasets/vda-demo/input.mp4 \
  -p config-key=configs/vda-city-traffic.tgz \
  -p output-prefix=runs/vda-demo/run-001 \
  --watch
```

## Submit auto-labeling only

```bash
argo submit -n paidf \
  --from workflowtemplate/paidf-vda-auto-labeling \
  -p video-key=datasets/vda-demo/input.mp4 \
  -p config-key=configs/vda-city-traffic.tgz \
  -p output-prefix=runs/vda-demo/al-001 \
  --watch
```

## UI

Use the Argo Workflows UI installed by the dependency:

```bash
kubectl -n paidf port-forward svc/paidf-argo-workflows-server 2746:2746
```

Then open `https://localhost:2746` (or configure an Ingress). The UI shows the
DAG, task status, logs, parameters, and artifacts.

## Mapping from OSMO to this chart

| OSMO concept | Lean chart replacement |
|---|---|
| `osmo workflow submit` | `argo submit --from workflowtemplate/...` |
| OSMO workflow YAML | Argo `WorkflowTemplate` |
| `{{input:N}}` mounts | Argo input artifacts |
| `{{output}}` mounts | Argo output artifacts |
| OSMO DATA credential | S3-compatible Secret + artifact repository |
| OSMO credential injection | Kubernetes Secret env/envFrom |
| OSMO model-cache URL | Reusable model-cache PVC |
| OSMO workflow UI/logs | Argo Workflows UI/logs |
