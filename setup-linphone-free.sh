#!/bin/bash
# Quick Setup Script for Free Asterisk + Linphone System
# Run this to automatically configure your system

echo "========================================"
echo "  Free Asterisk + Linphone Setup"
echo "========================================"
echo ""

# Backup existing configs
echo "[1/5] Backing up existing configs..."
mkdir -p /etc/asterisk/backup
cp /etc/asterisk/pjsip.conf /etc/asterisk/backup/pjsip.conf.backup 2>/dev/null
cp /etc/asterisk/extensions.conf /etc/asterisk/backup/extensions.conf.backup 2>/dev/null
cp /etc/asterisk/voicemail.conf /etc/asterisk/backup/voicemail.conf.backup 2>/dev/null

# Create PJSIP configuration
echo "[2/5] Creating PJSIP configuration..."
cat > /etc/asterisk/pjsip.conf << 'EOF'
;==============================================================================
; TRANSPORT CONFIGURATION
;==============================================================================

[transport-udp]
type=transport
protocol=udp
bind=0.0.0.0:5060

;==============================================================================
; TEMPLATES
;==============================================================================

[endpoint-basic](!)
type=endpoint
transport=transport-udp
context=from-internal
disallow=all
allow=opus
allow=ulaw
allow=alaw
direct_media=no
rtp_symmetric=yes
force_rport=yes
rewrite_contact=yes
ice_support=yes

[auth-userpass](!)
type=auth
auth_type=userpass

[aor-single](!)
type=aor
max_contacts=5
remove_existing=yes

;==============================================================================
; LINPHONE EXTENSIONS
;==============================================================================

[101](endpoint-basic)
auth=auth101
aors=101
callerid="Alice" <101>

[auth101](auth-userpass)
username=101
password=Alice@12345

[101](aor-single)
mailboxes=101@default

;------

[102](endpoint-basic)
auth=auth102
aors=102
callerid="Bob" <102>

[auth102](auth-userpass)
username=102
password=Bob@12345

[102](aor-single)
mailboxes=102@default

;------

[103](endpoint-basic)
auth=auth103
aors=103
callerid="Charlie" <103>

[auth103](auth-userpass)
username=103
password=Charlie@12345

[103](aor-single)
mailboxes=103@default

;------

[104](endpoint-basic)
auth=auth104
aors=104
callerid="Diana" <104>

[auth104](auth-userpass)
username=104
password=Diana@12345

[104](aor-single)
mailboxes=104@default

;------

[105](endpoint-basic)
auth=auth105
aors=105
callerid="Eve" <105>

[auth105](auth-userpass)
username=105
password=Eve@12345

[105](aor-single)
mailboxes=105@default

EOF

# Create Extensions configuration
echo "[3/5] Creating dialplan configuration..."
cat > /etc/asterisk/extensions.conf << 'EOF'
[general]
static=yes
writeprotect=no

[globals]

;==============================================================================
; INTERNAL CALLING CONTEXT
;==============================================================================

[from-internal]

;----- Direct Extension Dialing -----
exten => _1XX,1,NoOp(=== Calling Extension ${EXTEN} ===)
 same => n,NoOp(From: ${CALLERID(all)})
 same => n,GotoIf($["${DB_EXISTS(DND/${EXTEN})}" = "1"]?dnd)
 same => n,Dial(PJSIP/${EXTEN},30)
 same => n,GotoIf($["${DIALSTATUS}" = "BUSY"]?busy:unavail)
 same => n(unavail),VoiceMail(${EXTEN}@default,u)
 same => n,Hangup()
 same => n(busy),VoiceMail(${EXTEN}@default,b)
 same => n,Hangup()
 same => n(dnd),VoiceMail(${EXTEN}@default,su)
 same => n,Hangup()

;----- Voicemail Access -----
exten => *98,1,NoOp(Voicemail main menu)
 same => n,VoiceMailMain(${CALLERID(num)}@default)
 same => n,Hangup()

;----- Feature Codes -----
exten => *43,1,NoOp(Echo test)
 same => n,Answer()
 same => n,Playback(demo-echotest)
 same => n,Echo()
 same => n,Hangup()

exten => *44,1,NoOp(Speaking clock)
 same => n,Answer()
 same => n,SayUnixTime()
 same => n,Hangup()

exten => *76,1,NoOp(Enable DND)
 same => n,Set(DB(DND/${CALLERID(num)})=YES)
 same => n,Answer()
 same => n,Playback(do-not-disturb)
 same => n,Playback(activated)
 same => n,Hangup()

exten => *77,1,NoOp(Disable DND)
 same => n,DBdel(DND/${CALLERID(num)})
 same => n,Answer()
 same => n,Playback(do-not-disturb)
 same => n,Playback(de-activated)
 same => n,Hangup()

;----- Conference Room -----
exten => 9999,1,NoOp(Conference bridge)
 same => n,Answer()
 same => n,ConfBridge(1)
 same => n,Hangup()

;----- Test Extensions -----
exten => 500,1,NoOp(Playback test)
 same => n,Answer()
 same => n,Playback(hello-world)
 same => n,Playback(demo-congrats)
 same => n,Hangup()

exten => 501,1,NoOp(Music on hold)
 same => n,Answer()
 same => n,MusicOnHold()

exten => 555,1,NoOp(Caller ID test)
 same => n,Answer()
 same => n,Playback(silence/1)
 same => n,SayDigits(${CALLERID(num)})
 same => n,Hangup()

;----- Ring Groups -----
exten => 200,1,NoOp(Ring all extensions)
 same => n,Dial(PJSIP/101&PJSIP/102&PJSIP/103&PJSIP/104&PJSIP/105,30)
 same => n,VoiceMail(200@default,u)
 same => n,Hangup()

EOF

# Create Voicemail configuration
echo "[4/5] Creating voicemail configuration..."
cat > /etc/asterisk/voicemail.conf << 'EOF'
[general]
format=wav49|gsm|wav
serveremail=asterisk@localhost
attach=no
maxsilence=10
silencethreshold=128
maxlogins=3

[default]
101 => 1234,Alice,,,
102 => 1234,Bob,,,
103 => 1234,Charlie,,,
104 => 1234,Diana,,,
105 => 1234,Eve,,,
200 => 1234,Group Mailbox,,,

EOF

# Set permissions
echo "[5/5] Setting permissions..."
chown -R asterisk:asterisk /etc/asterisk/
chmod 640 /etc/asterisk/pjsip.conf
chmod 640 /etc/asterisk/voicemail.conf
chmod 640 /etc/asterisk/extensions.conf

# Get IP address
echo ""
echo "========================================"
echo "  Configuration Complete!"
echo "========================================"
echo ""
echo "Your Asterisk server IP addresses:"
ip addr show | grep "inet " | grep -v "127.0.0.1" | awk '{print "  - " $2}' | cut -d'/' -f1
echo ""
echo "========================================"
echo "  LINPHONE CONFIGURATION"
echo "========================================"
echo ""
echo "Configure Linphone with these details:"
echo ""
echo "Extension 101 (Alice):"
echo "  Username: 101"
echo "  Password: Alice@12345"
echo "  Domain: [YOUR_ASTERISK_IP]"
echo ""
echo "Extension 102 (Bob):"
echo "  Username: 102"
echo "  Password: Bob@12345"
echo "  Domain: [YOUR_ASTERISK_IP]"
echo ""
echo "Extension 103 (Charlie):"
echo "  Username: 103"
echo "  Password: Charlie@12345"
echo "  Domain: [YOUR_ASTERISK_IP]"
echo ""
echo "Extension 104 (Diana):"
echo "  Username: 104"
echo "  Password: Diana@12345"
echo "  Domain: [YOUR_ASTERISK_IP]"
echo ""
echo "Extension 105 (Eve):"
echo "  Username: 105"
echo "  Password: Eve@12345"
echo "  Domain: [YOUR_ASTERISK_IP]"
echo ""
echo "========================================"
echo "  FEATURE CODES"
echo "========================================"
echo ""
echo "  *43  - Echo test"
echo "  *44  - Speaking clock"
echo "  *76  - Enable Do Not Disturb"
echo "  *77  - Disable Do Not Disturb"
echo "  *98  - Check voicemail"
echo "  500  - Test playback"
echo "  555  - Caller ID test"
echo "  9999 - Conference room"
echo "  200  - Ring all extensions"
echo ""
echo "========================================"
echo "  NEXT STEPS"
echo "========================================"
echo ""
echo "1. Restart Asterisk:"
echo "   asterisk -rx 'core restart now'"
echo ""
echo "2. Or start if not running:"
echo "   asterisk -c"
echo ""
echo "3. Check endpoints:"
echo "   asterisk -rx 'pjsip show endpoints'"
echo ""
echo "4. Install Linphone on your devices"
echo ""
echo "5. Configure Linphone with credentials above"
echo ""
echo "6. Test by calling from one extension to another"
echo ""
echo "========================================"
echo ""
echo "SECURITY NOTE:"
echo "Change the default passwords in /etc/asterisk/pjsip.conf"
echo "before exposing to the internet!"
echo ""
echo "Full guide: /opt/stuntbanana/LINPHONE_FREE_GUIDE.md"
echo ""

exit 0
