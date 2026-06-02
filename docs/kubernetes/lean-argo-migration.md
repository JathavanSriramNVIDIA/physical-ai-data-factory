# Lean Kubernetes Migration: Argo Workflows Without a Custom Controller

This document describes the OSMO-free deployment path introduced under
`charts/paidf-lean/`.

The goal is one Helm release on a GPU-enabled Kubernetes cluster:

```bash
helm install paidf charts/paidf-lean -n paidf --create-namespace
```

No custom Kubernetes controller is required. Argo Workflows provides the DAG
engine and UI.

## Stack

Required:

- Kubernetes with GPU nodes.
- NVIDIA device plugin or GPU Operator.
- Argo Workflows, installed by the chart by default.
- S3-compatible artifact storage, either external or bundled MinIO.

Optional:

- Prometheus/Grafana/DCGM exporter for cluster and GPU metrics.
- Kueue later, if multiple users need queueing and fair-share GPU admission.

Not included in the lean baseline:

- Custom PAIDF controller.
- Volcano.
- Kubeflow.
- Airflow.
- Ray.

## What changed from OSMO

| OSMO surface | Lean Kubernetes surface |
|---|---|
| `osmo workflow submit` | `argo submit --from workflowtemplate/...` |
| OSMO `groups` / `tasks` | Argo DAG tasks |
| URL-backed `{{input:N}}` mounts | Argo input artifacts |
| URL-backed `{{output}}` mount | Argo output artifacts |
| OSMO credentials | Kubernetes Secrets |
| OSMO model-cache URLs | Reusable model-cache PVC |
| OSMO UI / logs | Argo UI / pod logs |

## Implemented workflows

The initial chart ports the most tractable VDA paths:

- `paidf-vda-model-cache`
- `paidf-vda-auto-labeling`
- `paidf-vda-augmentation-and-al`

These templates run the same public PAIDF containers used by the OSMO workflows:

- `nvcr.io/nvidia/paidf-augmentation:1.0.0`
- `nvcr.io/nvidia/paidf-auto-labeling:1.0.0`

The templates accept input video and config-bundle artifacts and write outputs
back to the configured Argo artifact repository.

## Config bundle contract

VDA workflows expect a `.tgz` artifact containing:

```text
workflow_config.yaml
augmentation/augmentation.yaml
augmentation/prompts/template_generation_system_prompt.md
augmentation/prompts/prompt_polishing_system_prompt.md
auto_labeling/auto_labeling_config.yaml
auto_labeling/question_bank.json
auto_labeling/prompts/event_analysis.md
```

This replaces the OSMO `localpath:` staging of cookbook files.

## DIG porting strategy

DIG should be ported stage-by-stage into the same chart:

1. Convert each OSMO group to an Argo template.
2. Replace `{{input:N}}` with named Argo input artifacts.
3. Replace `{{output}}` with named Argo output artifacts.
4. Move `localpath:` cookbooks into config-bundle artifacts or chart files.
5. Preserve the existing container images and inline run scripts initially.
6. Only after parity, consider moving long inline shell into versioned worker
   scripts or images.

Recommended port order:

1. `good_image_generation.yaml` (`usd2roi-render -> image-edit`)
2. `finetune.yaml`
3. `texture_defect_generation_day1_manual_roi.yaml`
4. `texture_defect_generation_day1_real_alignment.yaml`
5. `texture_defect_generation_day0.yaml`
6. `structural_defect_generation.yaml`

## Why not Kueue yet?

Kueue is useful for admission control and GPU fair sharing, but it is not a DAG
engine. The leanest useful product surface is Argo only. Add Kueue when the
cluster has real multi-tenant contention or quota requirements.

## UI

Argo Workflows UI is the primary UI:

- DAG progress
- task logs
- artifacts
- retries
- workflow history

For GPU utilization, add DCGM exporter and Grafana separately.
