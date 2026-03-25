#!/bin/bash
# Simplified SSL setup for Termux/proot - creates self-signed certificates
# Let's Encrypt won't work without a public domain and port 80/443 access

HOSTNAME=$(hostname)
CERT_DIR="/etc/letsencrypt/live/$HOSTNAME"

echo "=== Self-Signed SSL Certificate Setup for STUNT BANANA ==="
echo "Hostname: $HOSTNAME"
echo ""
echo "Note: This creates self-signed certificates for local testing."
echo "For production with SIP over TLS, you'll need proper SSL certificates."
echo ""

# Install OpenSSL if not present
if ! command -v openssl >/dev/null 2>&1; then
  echo "Installing OpenSSL..."
  apt-get update && apt-get install -y openssl
fi

# Create directory structure similar to Let's Encrypt
mkdir -p "$CERT_DIR"
mkdir -p /etc/letsencrypt/archive/$HOSTNAME

echo "=== Generating self-signed certificate ==="
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout "$CERT_DIR/privkey.pem" \
  -out "$CERT_DIR/cert.pem" \
  -subj "/C=US/ST=State/L=City/O=StuntBanana/CN=$HOSTNAME"

# Create chain and fullchain (same as cert for self-signed)
cp "$CERT_DIR/cert.pem" "$CERT_DIR/chain.pem"
cp "$CERT_DIR/cert.pem" "$CERT_DIR/fullchain.pem"

echo ""
echo "=== Certificate created successfully ==="
echo "Location: $CERT_DIR"
echo ""
echo "Files created:"
ls -lh "$CERT_DIR"
echo ""
echo "IMPORTANT: These are self-signed certificates."
echo "SIP clients will need to accept/trust this certificate."
echo "For production use, obtain proper SSL certificates."
echo ""
