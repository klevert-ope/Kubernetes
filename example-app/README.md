# Example Web Application

A simple Node.js web application demonstrating Kubernetes deployment patterns.

## Features

- Health check endpoints (`/health`, `/ready`)
- Environment variable configuration
- Graceful shutdown handling
- Non-root user in Docker container
- Resource information endpoint

## Building the Docker Image

```bash
# Build image
docker build -t example-web-app:latest .

# Test locally
docker run -p 3000:3000 -e APP_NAME="My App" -e APP_ENV="development" example-web-app:latest

# Access at http://localhost:3000
```

## Pushing to Registry

```bash
# Tag for your registry
docker tag example-web-app:latest your-registry/example-web-app:v1.0.0

# Push to registry
docker push your-registry/example-web-app:v1.0.0
```

## Endpoints

- `GET /` - Main endpoint with application info
- `GET /api` - Same as `/`
- `GET /health` - Health check (always returns 200)
- `GET /ready` - Readiness check (returns 503 for first 5 seconds)

## Environment Variables

- `PORT` - Server port (default: 3000)
- `APP_NAME` - Application name
- `APP_ENV` - Environment (development, staging, production)

## Using with Kubernetes

1. Build and push the Docker image to your registry
2. Update `k8s/deployment.yaml`:
   ```yaml
   image: your-registry/example-web-app:v1.0.0
   ```
3. Update `k8s/configmap.yaml`:
   ```yaml
   APP_NAME: "Example Web App"
   APP_ENV: "production"
   ```
4. Deploy using the deployment scripts

## Testing Locally

```bash
# Install dependencies (if needed)
npm install

# Run locally
PORT=3000 APP_NAME="Local Test" APP_ENV="development" node app.js

# Test endpoints
curl http://localhost:3000/
curl http://localhost:3000/health
curl http://localhost:3000/ready
```
