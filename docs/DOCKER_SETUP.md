# Docker Setup for Container Deployment

The CortexOne Agent uses Docker containers for Lambda deployment. Docker must be installed and running before building container images.

## Install Docker Desktop (macOS)

1. **Download Docker Desktop:**
   - Visit: https://www.docker.com/products/docker-desktop
   - Download for Mac (Apple Silicon or Intel)
   - Install the `.dmg` file

2. **Start Docker Desktop:**
   - Open Docker Desktop from Applications
   - Wait for it to fully start (whale icon in menu bar)
   - Ensure it shows "Docker Desktop is running"

3. **Verify Installation:**
   ```bash
   docker --version
   docker ps
   ```
   The `docker ps` command should return an empty list (not an error).

## Troubleshooting

### "Cannot connect to Docker daemon"

**Solution 1: Start Docker Desktop**
- Open Docker Desktop application
- Wait until the whale icon in the menu bar shows it's running
- The icon should not have a yellow/red indicator

**Solution 2: Check Docker Desktop Status**
```bash
# Check if Docker Desktop process is running
pgrep -x "Docker"

# Or check Docker socket
ls -la ~/.docker/run/docker.sock
```

**Solution 3: Restart Docker Desktop**
- Quit Docker Desktop (right-click whale icon → Quit)
- Restart Docker Desktop
- Wait for it to fully initialize

### Docker Desktop Not Starting

- Check system requirements (macOS version, RAM, etc.)
- Ensure no other virtualization software is conflicting
- Try restarting your Mac
- Check Docker Desktop logs:
  ```bash
  # View Docker Desktop logs
  tail -f ~/Library/Containers/com.docker.docker/Data/log/vm/dockerd.log
  ```

## Alternative: Docker via Homebrew

If you prefer command-line installation:

```bash
# Install Docker via Homebrew
brew install --cask docker

# Start Docker Desktop
open -a Docker
```

## Verify Docker Works

After starting Docker Desktop, verify it's working:

```bash
# Check Docker version
docker --version

# Run a test container
docker run hello-world

# Check Docker info
docker info
```

All commands should execute without errors.

## Next Steps

Once Docker is running, you can proceed with deployment:

```bash
# Build and push container image
./scripts/build_and_push_container.sh

# Deploy to AWS
./scripts/deploy_to_aws_env.sh dev
```
