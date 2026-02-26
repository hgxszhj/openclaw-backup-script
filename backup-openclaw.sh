#!/bin/bash

set -e

BACKUP_DATE=$(date +%Y%m%d_%H%M%S)
BACKUP_DIR="/tmp/openclaw-backup-$BACKUP_DATE"
REPO_CONFIG="hgxszhj/openclaw-config"
REPO_SKILLS="hgxszhj/openclaw-skills"

echo "=== OpenClaw Backup Script ==="
echo "Date: $BACKUP_DATE"
echo ""

mkdir -p "$BACKUP_DIR/config"
mkdir -p "$BACKUP_DIR/skills"
mkdir -p "$BACKUP_DIR/certs"
mkdir -p "$BACKUP_DIR/devices"

echo "[1/6] Backing up config files..."
cp /root/.openclaw/openclaw.json "$BACKUP_DIR/config/"
cp /root/.openclaw/config.json "$BACKUP_DIR/config/"
cp -r /root/.openclaw/credentials "$BACKUP_DIR/config/" 2>/dev/null || true
echo "      ✓ Config saved"

echo "[2/6] Backing up skills..."
if [ -L /root/.openclaw/skills ]; then
    cp -r "$(readlink -f /root/.openclaw/skills)" "$BACKUP_DIR/skills/custom-skills"
fi
if [ -d /root/.openclaw/workspace/skills ]; then
    cp -r /root/.openclaw/workspace/skills "$BACKUP_DIR/skills/workspace-skills"
fi
echo "      ✓ Skills saved"

echo "[3/6] Backing up devices (paired devices)..."
cp -r /root/.openclaw/devices "$BACKUP_DIR/"
echo "      ✓ Devices saved"

echo "[4/6] Backing up certificates..."
cp -r /root/.openclaw/certs "$BACKUP_DIR/certs/"
echo "      ✓ Certificates saved"

echo "[5/6] Creating archive..."
cd "$BACKUP_DIR"
tar -czf "openclaw-backup-$BACKUP_DATE.tar.gz" config skills devices certs
echo "      ✓ Archive created"

echo "[6/6] Uploading to GitHub..."
echo "      Uploading config to $REPO_CONFIG..."
cd "$BACKUP_DIR/config"
git init 2>/dev/null || true
git config user.email "backup@openclaw.local"
git config user.name "OpenClaw Backup"
git add .
git commit -m "Backup: $BACKUP_DATE" 2>/dev/null || true
gh repo clone "$REPO_CONFIG" /tmp/repo-config-temp 2>/dev/null || git clone "https://github.com/$REPO_CONFIG.git" /tmp/repo-config-temp
cp /root/.openclaw/openclaw.json /tmp/repo-config-temp/
cp /root/.openclaw/config.json /tmp/repo-config-temp/
cd /tmp/repo-config-temp
git add .
git commit -m "Backup: $BACKUP_DATE" 2>/dev/null || true
git push origin main 2>/dev/null || git push origin master 2>/dev/null || true

echo "      Uploading skills to $REPO_SKILLS..."
gh repo clone "$REPO_SKILLS" /tmp/repo-skills-temp 2>/dev/null || git clone "https://github.com/$REPO_SKILLS.git" /tmp/repo-skills-temp
rm -rf /tmp/repo-skills-temp/*
mkdir -p /tmp/repo-skills-temp/skills
if [ -L /root/.openclaw/skills ]; then
    cp -r "$(readlink -f /root/.openclaw/skills)" /tmp/repo-skills-temp/skills/custom
fi
if [ -d /root/.openclaw/workspace/skills ]; then
    cp -r /root/.openclaw/workspace/skills /tmp/repo-skills-temp/skills/workspace
fi
cd /tmp/repo-skills-temp
git add .
git commit -m "Backup: $BACKUP_DATE" 2>/dev/null || true
git push origin main 2>/dev/null || git push origin master 2>/dev/null || true

echo ""
echo "=== Backup Complete ==="
echo "Local archive: $BACKUP_DIR/openclaw-backup-$BACKUP_DATE.tar.gz"
echo "Uploaded to:"
echo "  - $REPO_CONFIG"
echo "  - $REPO_SKILLS"
echo ""
echo "=== Restore Instructions ==="
echo "1. Clone the repos:"
echo "   git clone https://github.com/$REPO_CONFIG.git ~/.openclaw-config"
echo "   git clone https://github.com/$REPO_SKILLS.git ~/.openclaw-skills"
echo ""
echo "2. Copy files:"
echo "   cp ~/.openclaw-config/openclaw.json ~/.openclaw/"
echo "   cp ~/.openclaw-config/config.json ~/.openclaw/"
echo "   cp -r ~/.openclaw-config/credentials ~/.openclaw/  (if needed)"
echo "   cp -r ~/.openclaw-skills/skills/* ~/.openclaw/skills/  (or workspace/skills)"
echo ""
echo "3. Restart OpenClaw:"
echo "   openclaw gateway restart"
