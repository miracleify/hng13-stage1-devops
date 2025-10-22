# HNG Stage 1 - Automated Deployment Bash Script

## Project Overview
This project is a **DevOps Stage 1 task** from HNG Internship.  
The goal is to create a **production-grade Bash script** (`deploy.sh`) that automates the setup, deployment, and configuration of a Dockerized Node.js application.

The script is designed to:

- Collect user input (Git repo URL, PAT, branch, SSH details, application port)
- Clone or pull the repository and switch to the specified branch
- Validate Docker configuration files (`Dockerfile` / `docker-compose.yml`)
- Deploy the Dockerized application
- Configure Nginx as a reverse proxy
- Log all actions with timestamps and handle errors gracefully
- Ensure idempotency and cleanup of old containers

> **Note:** The script has been tested **locally using Docker on macOS**. To fully deploy on a remote Linux server, SSH access and Ubuntu/Debian-based environment are required.

---

## Folder Structure

hng-deploy-task/
├── app.js # Node.js application entry point
├── package.json # Node.js dependencies
├── Dockerfile # Docker image configuration
├── docker-compose.yml # Docker Compose setup
├── deploy.sh # Deployment Bash script
└── README.md # Project documentation


---

## Usage

1. **Make the script executable**
```bash
chmod +x deploy.sh


Run the deployment script

./deploy.sh