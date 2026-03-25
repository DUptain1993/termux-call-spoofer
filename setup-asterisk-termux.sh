#!/bin/bash
# Modified STUNT BANANA Asterisk setup for proot-distro Ubuntu in Termux
# No sudo, no systemd service, adapted for limited permissions

SCRIPTDIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" >/dev/null 2>&1 && pwd )"

echo "=== STUNT BANANA Setup for Termux/proot-distro ==="
echo "This script has been adapted to run without sudo and AWS dependencies"
echo ""

if [ -d ~/asterisk ]; then
  echo "A directory already exists at $HOME/asterisk"
  echo "Remove it before running this script."
  exit 1
fi

if [ -d /etc/asterisk ]; then
  echo "A directory already exists at /etc/asterisk"
  echo "Remove it or back it up because this script will destroy it."
  exit 1
fi

if [ ! -f ./etc-asterisk/asterisk.conf ]; then
  echo "You didn't clone this repository with submodules"
  echo "run: git submodule update --init"
  exit 1
fi

# Update package lists
echo "=== Updating package lists ==="
apt-get -y update

# Install basic tools
echo "=== Installing basic tools ==="
apt-get -y install dos2unix lame gawk sed

# Note: ssmtp not installed by default - can add later if needed for email

# Install prerequisites for Asterisk
echo "=== Installing Asterisk prerequisites ==="
# We'll manually install key dependencies since install_prereq expects sudo
apt-get install -y subversion libpjproject-dev libasound2-dev libjack-dev \
  libresample1-dev libogg-dev libvorbis-dev libical-dev libiksemel-dev \
  libgmime-3.0-dev libcorosync-common-dev libcpg-dev libcfg-dev \
  libsrtp2-dev libspandsp-dev libbluetooth-dev libunbound-dev libsndfile1-dev \
  libneon27-dev libgmime-3.0-dev libunixodbc-dev freetds-dev libsnmp-dev \
  libgnutls28-dev doxygen graphviz liblua5.2-dev 2>/dev/null || \
  echo "Some prereq packages not available - continuing with available deps..."

# Get MP3 source
echo "=== Getting MP3 source ==="
cd $SCRIPTDIR/asterisk
./contrib/scripts/get_mp3_source.sh

# Configure Asterisk
echo "=== Configuring Asterisk ==="
cd $SCRIPTDIR/asterisk
./configure --prefix=/usr --sysconfdir=/etc --localstatedir=/var

# Build menuselect
echo "=== Building menuselect ==="
cd menuselect
make
cd ..

# Configure modules
echo "=== Configuring Asterisk modules ==="
./menuselect/menuselect --enable format_mp3 --enable format_wav --enable EXTRA-SOUNDS-EN-GSM menuselect.makeopts

# Build Asterisk
echo "=== Building Asterisk (this will take a while) ==="
# Limit parallel jobs to 1 to avoid OOM kills in Termux proot
# Signal 9 (SIGKILL) typically means out-of-memory
echo "Using single-threaded compilation to avoid memory exhaustion..."
make -j1

# Install Asterisk
echo "=== Installing Asterisk ==="
make install

# Skip make config (systemd service) - we'll run manually
echo "Skipping systemd service installation (not needed in proot)"

# Install logrotate config if possible
make install-logrotate 2>/dev/null || echo "Logrotate config not installed (may require sudo)"

# Set up configuration
echo "=== Setting up Asterisk configuration ==="
rm -rf /etc/asterisk
mkdir -p /etc/asterisk
cp -rf $SCRIPTDIR/etc-asterisk/* /etc/asterisk/

# Create asterisk user if it doesn't exist
if ! id asterisk >/dev/null 2>&1; then
  echo "=== Creating asterisk user ==="
  useradd -U -s /usr/sbin/nologin -M asterisk 2>/dev/null || echo "Could not create asterisk user - will run as root"
fi

# Extract sounds
echo "=== Installing sound files ==="
mkdir -p /var/lib/asterisk
tar xfz $SCRIPTDIR/sounds.tgz -C /var/lib/asterisk

# Create necessary directories and set permissions
echo "=== Setting up directories and permissions ==="
mkdir -p /var/lib/asterisk /var/log/asterisk /var/spool/asterisk /var/run/asterisk
chown -R asterisk:asterisk /var/lib/asterisk /var/log/asterisk /var/spool/asterisk /var/run/asterisk 2>/dev/null || \
  echo "Warning: Could not change ownership to asterisk user - files may be owned by root"

# Update default config if it exists
if [ -f /etc/default/asterisk ]; then
  sed -i 's/#AST_/AST_/g' /etc/default/asterisk
fi

# Change letsencrypt folder permissions so asterisk user can access them
if [ -d /etc/letsencrypt ]; then
  echo "=== Setting Let's Encrypt permissions ==="
  chgrp -R asterisk /etc/letsencrypt 2>/dev/null || true
  find /etc/letsencrypt -type d -exec chmod g+rx {} \; 2>/dev/null || true
  find /etc/letsencrypt -type f -exec chmod g+r {} \; 2>/dev/null || true
fi

echo ""
echo "=== Asterisk installation complete! ==="
echo ""
echo "IMPORTANT NOTES FOR TERMUX/PROOT:"
echo "1. Create configuration files in /etc/asterisk/private/ (see README.md)"
echo "2. To start Asterisk manually, run:"
echo "   asterisk -c    (foreground with console)"
echo "   asterisk       (background daemon)"
echo "3. To connect to running Asterisk console:"
echo "   asterisk -r"
echo "4. To stop Asterisk:"
echo "   asterisk -rx 'core stop now'"
echo ""
echo "5. Since you're in proot without AWS, you'll need to:"
echo "   - Skip Let's Encrypt SSL setup (use self-signed certs or disable TLS)"
echo "   - Configure for your local network (no EIP needed)"
echo "   - Set up SIP trunk provider with your local/public IP"
echo ""
