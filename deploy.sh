#!/bin/bash

# ------------------------------------------
# deploy.sh - Automated deployment for Docker app
# ------------------------------------------

set -e  # Exit on any error
set -o pipefail

# ----------------------------
# Logging
# ----------------------------
LOG_FILE="deploy_$(date +'%Y%m%d_%H%M%S').log"
log() {
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

trap 'log "Unexpected error occurred. Exiting."; exit 1' ERR

# ----------------------------
# Step 1: Collect Parameters
# ----------------------------
read -p "Git repo URL: " GIT_URL
read -p "Personal Access Token (PAT): " PAT
read -p "Branch name (default: main): " BRANCH
BRANCH=${BRANCH:-main}

read -p "SSH Username: " SSH_USER
read -p "Server IP: " SSH_HOST
read -p "SSH key path: " SSH_KEY
read -p "App container port: " APP_PORT

# ----------------------------
# Step 2: Clone Repo (locally first)
# ----------------------------
APP_NAME=$(basename "$GIT_URL" .git)
if [ -d "$APP_NAME" ]; then
    log "Directory exists. Pulling latest changes..."
    cd "$APP_NAME"
    git fetch
    git checkout "$BRANCH"
    git pull origin "$BRANCH"
else
    log "Cloning repo..."
    git clone -b "$BRANCH" "https://$PAT@$GIT_URL" "$APP_NAME"
    cd "$APP_NAME"
fi

# Check Dockerfile or docker-compose.yml
if [ ! -f Dockerfile ] && [ ! -f docker-compose.yml ]; then
    log "Error: Dockerfile or docker-compose.yml not found!"
    exit 1
fi
log "Docker configuration files found."

# ----------------------------
# Step 3: Deploy to Remote Server
# ----------------------------
log "Starting remote deployment..."
ssh -i "$SSH_KEY" "$SSH_USER@$SSH_HOST" bash << EOF
set -e
echo "Updating packages..."
sudo apt-get update -y

# Install Docker if missing
if ! command -v docker &> /dev/null; then
  echo "Installing Docker..."
  sudo apt-get install -y docker.io
  sudo systemctl enable docker
  sudo systemctl start docker
fi

# Install Docker Compose if missing
if ! command -v docker-compose &> /dev/null; then
  echo "Installing Docker Compose..."
  sudo apt-get install -y docker-compose
fi

# Install Nginx if missing
if ! command -v nginx &> /dev/null; then
  echo "Installing Nginx..."
  sudo apt-get install -y nginx
  sudo systemctl enable nginx
  sudo systemctl start nginx
fi

# Clean old containers
docker-compose -f $APP_NAME/docker-compose.yml down || true

# Copy files from local to remote
rsync -avz -e "ssh -i $SSH_KEY" ../$APP_NAME/ "$SSH_USER@$SSH_HOST:~/$APP_NAME/"

cd ~/$APP_NAME
docker-compose up -d --build

# Configure Nginx as reverse proxy
NGINX_CONF="/etc/nginx/sites-available/$APP_NAME"
sudo bash -c "cat > \$NGINX_CONF" << EOC
server {
    listen 80;
    server_name _;
    location / {
        proxy_pass http://localhost:$APP_PORT;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
    }
}
EOC

sudo ln -sf \$NGINX_CONF /etc/nginx/sites-enabled/
sudo nginx -t
sudo systemctl reload nginx

echo "Deployment finished successfully!"
EOF

log "Remote deployment completed!"
