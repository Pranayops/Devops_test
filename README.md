# Orders Service

A small Flask service with `GET /health` and `GET /orders`.

## How to run locally

Run the tests (Linux or Mac):

```bash
cd app
python3 -m venv .venv && . .venv/bin/activate
pip install -r requirements.txt -r requirements-dev.txt
pytest
```

Run the app with Docker:

```bash
docker build -t orders-service:local .
docker run -d --name orders -p 5000:5000 orders-service:local
curl http://localhost:5000/health
```

## How to deploy

1. Create the ECR repository `orders-service` in `us-east-1`.
2. Start Jenkins: `docker compose -f jenkins/docker-compose.yml up -d --build`
3. Add Jenkins credentials `AWS_CRED` and `aws-account-id`.
4. Run the pipeline to test, build and push the image.
5. Set `image_tag` and `alarm_email` in `terraform.tfvars`.
6. From the `terraform` folder, run `terraform init` and `terraform apply`.
7. Confirm the SNS email.
8. To clean up, run `terraform destroy`, then delete the ECR repository.

## Decisions and trade-offs

- **Single EC2 instance:** cheap and simple, but no high availability.
- **Session Manager instead of SSH:** no port 22 or SSH keys.
- **Images tagged with commit SHA:** easy to trace and roll back.
- **ECR created manually:** quicker, but not managed by Terraform.
- **Local Terraform state:** fine for one person, not for a team.
- **Plain HTTP on port 5000:** no load balancer, to control cost.

## Issues found in the starter code

| Area | Issue | Fix |
| --- | --- | --- |
| App | Listened only on `127.0.0.1` | Changed to `0.0.0.0` |
| App | Debug mode on (security risk) | `debug=False` |
| Dockerfile | `python:latest` and root user | Slim 3.12 image, non-root user |
| Dockerfile | No health check | Added `HEALTHCHECK` and multi-stage build |
| Jenkinsfile | AWS keys written in the file | Moved to Jenkins credentials. The old keys are still in Git history and must be revoked by their owner |
| Jenkinsfile | Incomplete, used `latest` tag | Added test, build, push, cleanup and SHA tag |
| Terraform | IAM permissions too wide | Limited to ECR pull, logs and SSM |
| Terraform | SSH open to everyone | Removed, using Session Manager |
| Terraform | Incomplete EC2 setup | Added user data, variables, output and monitoring |

## SLI and SLO

- **SLI:** percentage of `GET /health` requests returning 200.
- **SLO:** 99% over a month.

## Estimated monthly cost if left running

| Item | USD |
| --- | --- |
| t3.micro, 730 hours | 7.60 |
| Public IPv4 address | 3.65 |
| 8 GB gp3 disk | 0.65 |
| ECR, logs, alarm, SNS (low usage) | 0.50 |
| **Total (approx.)** | **12.40** |

## What I would improve with more time

- Store Terraform state in S3.
- Add Trivy image scanning.
- Deploy automatically from Jenkins.

## AI prompts used

I used AI for guidance on Docker, Jenkins, Terraform, troubleshooting and README formatting.

- "I have to do. Please guide me in systematic format."
- "I'm new in this, so I need like completely beginner friendly everything."
- "Just review my this file our Docker file."
- "Guide me fully. I have to complete this."
