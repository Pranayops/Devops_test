# Orders Service

A small Flask service with `GET /health` and `GET /orders`. See the assessment brief for your tasks.

## Quick start

Run the tests:

```bash
cd app
python3 -m venv .venv && . .venv/bin/activate
pip install -r requirements.txt -r requirements-dev.txt
pytest
```

Start the local Jenkins (first build takes a few minutes):

```bash
docker compose -f jenkins/docker-compose.yml up -d --build
```

Then open http://localhost:8080. This Jenkins is for local use only.

---

Replace everything below with your write-up.

## How to run and deploy

In VS code
 created a docker file , run application locally first
 docker build -t order-service_1:local .
 docker run -d --name orders -p  5000:5000 order-service_1:local
 curl http://localhost:5000/health

## Decisions and trade-offs

- Single EC2 instance: cheap and simple, but no high availability.
- Session Manager instead of SSH: no port 22 or SSH keys.
- Images tagged with commit SHA: traceable and easy to roll back.
- ECR created manually: quicker, but not managed by Terraform.
- Local Terraform state: fine for one person, not for a team.
- Plain HTTP on port 5000: no load balancer, to control cost.

## Deploy
- Create the ECR repository orders-service in us-east-1.
- Start Jenkins: docker compose -f jenkins/docker-compose.yml up -d --build
- Add credentials AWS_CRED  req user and aws-account-id 
- Run the pipeline to test, build and push the image.
-  In terraform, set image_tag and alarm_email in terraform.tfvars.
- Run terraform init and terraform apply, then confirm the SNS email.
- Clean up with terraform destroy, then delete the ECR repository.

## Issues found in the starter code /Task 5

1. Application (main.py)
- Changed host from localhost to 0.0.0.0.
- Disabled debug mode (debug=False).

2. Dockerfile
- Used a slim Python base image.
- Added a non-root user and HEALTHCHECK.
- Implemented a multi-stage build to reduce image size.

3. Jenkinsfile
- Completed the incomplete Jenkins pipeline.
- Added checkout, linting, testing, Docker build and ECR push stages.
- Configured AWS credentials and account ID securely using Jenkins Credentials.
- Added post-build cleanup and status reporting.

4. Terraform
- Completed missing IAM configurations.
- Fixed incomplete EC2 configurations.
- Created `userdata.sh` for automatic instance setup and deployment.
- Added a separate monitoring configuration file for CloudWatch and SNS.

## SLI and SLO

- SLI: percentage of `GET /health` checks returning 200.
- SLO: 99% since last deployed

## Estimated monthly cost if left running

t3.micro, 730 hours  7.60 USD
Public IPv4 address  3.65 USD
8 GB gp3 disk        0.65 USD
ECR, logs, alarm, SNS at low usage  0.50 usd
Total about 12.50 USD

## What I would improve with more time

remote state in S3,
Trivy scanning, automatic deployment from Jenkins.

## AI prompts used

 to create tf files & some help in jenkins pipline

