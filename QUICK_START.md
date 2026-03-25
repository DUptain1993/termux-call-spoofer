# Asterisk Quick Start Guide

## 🚀 5-Minute Setup (After Provider Registration)

### Step 1: Get Your Provider Info

You need from your SIP provider:
- SIP Server: `sip.provider.com`
- Username: `your_account`
- Password: `your_password`
- Your DID: `+12125551234`

**Recommended Provider for Beginners:** VoIP.ms or Twilio

---

### Step 2: Configure PJSIP

Edit `/etc/asterisk/pjsip.conf`:

```bash
nano /etc/asterisk/pjsip.conf
```

Paste this template (replace CAPITALIZED values):

```ini
[transport-udp]
type=transport
protocol=udp
bind=0.0.0.0:5060

[MY_TRUNK]
type=registration
transport=transport-udp
outbound_auth=MY_TRUNK-auth
server_uri=sip:SIP_SERVER_HERE
client_uri=sip:YOUR_USERNAME@SIP_SERVER_HERE
retry_interval=60

[MY_TRUNK-auth]
type=auth
auth_type=userpass
username=YOUR_USERNAME
password=YOUR_PASSWORD

[MY_TRUNK]
type=identify
endpoint=MY_TRUNK
match=SIP_SERVER_IP_OR_DOMAIN

[MY_TRUNK]
type=aor
contact=sip:SIP_SERVER_HERE

[MY_TRUNK]
type=endpoint
transport=transport-udp
context=from-trunk
disallow=all
allow=ulaw
allow=alaw
outbound_auth=MY_TRUNK-auth
aors=MY_TRUNK
```

---

### Step 3: Configure Dialplan

Edit `/etc/asterisk/extensions.conf`:

```bash
nano /etc/asterisk/extensions.conf
```

Paste this template:

```ini
[from-trunk]
; Incoming calls - answers and plays hello
exten => YOUR_DID_NUMBER,1,Answer()
 same => n,Playback(hello-world)
 same => n,Hangup()

[from-internal]
; Outbound - dial 11-digit numbers
exten => _1NXXNXXXXXX,1,Set(CALLERID(num)=YOUR_DID_NUMBER)
 same => n,Dial(PJSIP/${EXTEN}@MY_TRUNK)
 same => n,Hangup()

; Echo test
exten => 600,1,Answer()
 same => n,Echo()
 same => n,Hangup()
```

Replace:
- `YOUR_DID_NUMBER` = Your phone number (e.g., 12125551234)
- `MY_TRUNK` = Must match name in pjsip.conf

---

### Step 4: Start Asterisk

```bash
asterisk -cvvv
```

Check registration (in Asterisk console):
```
pjsip show registrations
```

Should show: `Registered`

---

### Step 5: Test It!

**Test incoming:** Call your DID number from your phone

**Test outbound:** From Asterisk console:
```
channel originate PJSIP/+1YOUR_CELL_NUMBER@MY_TRUNK application Playback hello-world
```

---

## 📞 Common Commands

```bash
# Start
asterisk -c

# Connect to running
asterisk -r

# Stop
asterisk -rx "core stop now"

# Check status
asterisk -rx "pjsip show registrations"
asterisk -rx "pjsip show endpoints"
asterisk -rx "core show channels"

# Reload config
asterisk -rx "core reload"
```

---

## 🔧 Troubleshooting

**Registration fails?**
```bash
# Check logs
tail -f /var/log/asterisk/full

# Enable debug
asterisk -rx "pjsip set logger on"
```

**No audio?**
- Open UDP ports 10000-20000 on firewall
- Add to `/etc/asterisk/rtp.conf`:
```ini
[general]
rtpstart=10000
rtpend=20000
```

**Still stuck?**
See full guide: `/opt/stuntbanana/ASTERISK_SETUP_GUIDE.md`

---

## 📋 Provider Quick Configs

### VoIP.ms
```ini
server_uri=sip:atlanta.voip.ms
# Username: Your main account number
# Server: atlanta.voip.ms (or other PoP)
```

### Twilio
```ini
server_uri=sip:YOURNAME.pstn.twilio.com
# Get credentials from Twilio Elastic SIP Trunking
```

### Flowroute
```ini
server_uri=sip:sip.flowroute.com
# Username: Your access key
# Password: Your secret key
```

---

That's it! You should have a working Asterisk PBX in 5 minutes. 🎉
