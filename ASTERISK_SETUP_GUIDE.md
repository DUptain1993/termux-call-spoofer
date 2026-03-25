# Asterisk Setup Guide for Termux/Proot
## Complete Prerequisites and Configuration Guide

---

## Table of Contents
1. [Prerequisites](#prerequisites)
2. [SIP Trunk Providers](#sip-trunk-providers)
3. [Network Requirements](#network-requirements)
4. [Configuration Steps](#configuration-steps)
5. [Testing Your Setup](#testing-your-setup)
6. [Troubleshooting](#troubleshooting)

---

## Prerequisites

### 1. **What You Need Before Starting**

#### A. SIP Trunk Provider Account
You need a VoIP service provider to connect your Asterisk PBX to the public telephone network.

**What is a SIP Trunk?**
- A SIP trunk is a virtual phone line that connects your Asterisk PBX to the internet telephone network
- Allows you to make and receive phone calls over the internet
- Replaces traditional phone lines with VoIP technology

#### B. Network Information
- Public IP address or domain name (for receiving calls)
- Port forwarding capability on your router (if behind NAT)
- Stable internet connection (recommended: 100 kbps per concurrent call)

#### C. Phone Numbers
- A phone number from your trunk provider (DID - Direct Inward Dialing)
- Optional: Multiple numbers for different purposes

---

## SIP Trunk Providers

### **Recommended Providers for Testing/Small Use:**

#### 1. **Twilio** (Best for Developers)
- **Website:** https://www.twilio.com
- **Pros:** 
  - Easy API integration
  - Great documentation
  - Free trial credit ($15-20)
  - Pay-as-you-go pricing
- **Cons:**
  - More expensive for high volume
  - Requires verified caller ID
- **Pricing:** ~$1/month per number, ~$0.01-0.02/minute
- **Best for:** Testing, development, low-volume use

#### 2. **Vonage (Nexmo)** 
- **Website:** https://www.vonage.com/communications-apis/
- **Pros:**
  - Good API
  - Competitive pricing
  - Global coverage
- **Cons:**
  - Requires business verification for some features
- **Pricing:** ~$1/month per number, ~$0.01/minute
- **Best for:** Medium-volume business use

#### 3. **Bandwidth.com**
- **Website:** https://www.bandwidth.com
- **Pros:**
  - Reliable network
  - Good voice quality
  - Direct carrier network
- **Cons:**
  - Higher minimum commitments
  - Verification required
- **Pricing:** ~$0.50-1/month per number, ~$0.005-0.01/minute
- **Best for:** Business/production use

#### 4. **Flowroute**
- **Website:** https://www.flowroute.com
- **Pros:**
  - Asterisk-friendly
  - Simple pricing
  - No setup fees
- **Cons:**
  - Limited international coverage
- **Pricing:** ~$1.25/month per number, ~$0.01/minute
- **Best for:** Small business, Asterisk enthusiasts

#### 5. **VoIP.ms** (Popular with Asterisk Community)
- **Website:** https://voip.ms
- **Pros:**
  - Very Asterisk-friendly
  - Detailed SIP settings provided
  - Low cost
  - Good for beginners
- **Cons:**
  - Basic interface
  - Limited API
- **Pricing:** ~$0.85/month per number, ~$0.009/minute
- **Best for:** Asterisk beginners, hobbyists

#### 6. **Telnyx**
- **Website:** https://telnyx.com
- **Pros:**
  - Developer-friendly
  - Real-time API
  - Good pricing
  - No monthly minimums
- **Cons:**
  - Newer company
- **Pricing:** ~$1/month per number, ~$0.004-0.01/minute
- **Best for:** Developers, medium-volume use

---

## Information You'll Need from Your Trunk Provider

Once you sign up with a provider, you'll receive:

1. **SIP Server/Domain:** e.g., `sip.provider.com` or `12.34.56.78`
2. **Username/Account ID:** Your SIP username
3. **Password/Auth Secret:** Your authentication password
4. **DID Number(s):** Your phone number(s) in E.164 format (e.g., +12125551234)
5. **Codec Support:** Which audio codecs are supported (usually ulaw, alaw, g729)
6. **Registration Required:** Whether you need to register (most providers: yes)
7. **IP Authentication:** Some providers also support IP-based auth

---

## Network Requirements

### 1. **Ports to Forward (if behind NAT/firewall)**

For SIP and RTP traffic, you need to open:

```
UDP 5060      - SIP signaling
UDP 10000-20000 - RTP media (audio/video streams)
```

### 2. **Dynamic DNS (if no static IP)**

If you don't have a static public IP:
- Use a Dynamic DNS service (DynDNS, No-IP, Cloudflare DDNS)
- Configure your router to update the DDNS service
- Use the DDNS hostname in your Asterisk configuration

### 3. **NAT Considerations**

In Termux/proot, you're likely behind multiple layers of NAT:
- Android device NAT
- Home router NAT
- Possibly carrier-grade NAT (mobile networks)

**Solution:** Use a VPN or use your trunk provider's NAT traversal features

---

## Configuration Steps

### Step 1: Create Private Configuration Directory

```bash
mkdir -p /etc/asterisk/private
chmod 700 /etc/asterisk/private
```

### Step 2: Configure SIP Trunk (PJSIP - Modern Method)

Create `/etc/asterisk/pjsip.conf`:

```ini
[transport-udp]
type=transport
protocol=udp
bind=0.0.0.0:5060
external_media_address=YOUR_PUBLIC_IP
external_signaling_address=YOUR_PUBLIC_IP

[trunk-provider]
type=registration
transport=transport-udp
outbound_auth=trunk-provider-auth
server_uri=sip:sip.yourprovider.com
client_uri=sip:YOUR_USERNAME@sip.yourprovider.com
retry_interval=60

[trunk-provider-auth]
type=auth
auth_type=userpass
username=YOUR_USERNAME
password=YOUR_PASSWORD

[trunk-provider]
type=identify
endpoint=trunk-provider
match=SIP_SERVER_IP

[trunk-provider]
type=aor
contact=sip:sip.yourprovider.com

[trunk-provider]
type=endpoint
transport=transport-udp
context=from-trunk
disallow=all
allow=ulaw
allow=alaw
outbound_auth=trunk-provider-auth
aors=trunk-provider
from_user=YOUR_USERNAME
```

**Replace:**
- `YOUR_PUBLIC_IP` - Your public IP or DDNS hostname
- `sip.yourprovider.com` - Your provider's SIP server
- `YOUR_USERNAME` - Your SIP username/account ID
- `YOUR_PASSWORD` - Your SIP password
- `SIP_SERVER_IP` - Your provider's server IP address

### Step 3: Configure Dialplan

Create `/etc/asterisk/extensions.conf`:

```ini
[general]
static=yes
writeprotect=no
clearglobalvars=no

[globals]
; Your DID number
MY_DID=12125551234

[from-trunk]
; Incoming calls from your trunk provider
exten => ${MY_DID},1,NoOp(Incoming call from ${CALLERID(num)})
 same => n,Answer()
 same => n,Playback(hello-world)
 same => n,Hangup()

; If provider sends calls without country code
exten => 2125551234,1,Goto(from-trunk,${MY_DID},1)

[from-internal]
; Outbound calling pattern - 11 digit North American
exten => _1NXXNXXXXXX,1,NoOp(Outbound call to ${EXTEN})
 same => n,Set(CALLERID(num)=${MY_DID})
 same => n,Dial(PJSIP/${EXTEN}@trunk-provider,60)
 same => n,Hangup()

; International calls (00 + country code)
exten => _00.,1,NoOp(International call to ${EXTEN})
 same => n,Set(CALLERID(num)=${MY_DID})
 same => n,Dial(PJSIP/${EXTEN:2}@trunk-provider,60)
 same => n,Hangup()

; Test extension - Echo test
exten => 600,1,NoOp(Echo test)
 same => n,Answer()
 same => n,Echo()
 same => n,Hangup()

; Test extension - Playback
exten => 601,1,NoOp(Playback test)
 same => n,Answer()
 same => n,Playback(hello-world)
 same => n,Playback(tt-monkeys)
 same => n,Hangup()
```

### Step 4: Configure SIP Phones (Optional)

If you want to connect SIP phones/softphones to your Asterisk:

Add to `/etc/asterisk/pjsip.conf`:

```ini
[6001]
type=endpoint
context=from-internal
disallow=all
allow=ulaw
allow=alaw
auth=6001
aors=6001
transport=transport-udp

[6001]
type=auth
auth_type=userpass
username=6001
password=SecurePassword123

[6001]
type=aor
max_contacts=5
```

### Step 5: Configure Codecs

Edit `/etc/asterisk/codecs.conf`:

```ini
[speex]
quality => 10
complexity => 10

[plc]
genericplc => true
```

### Step 6: Configure RTP

Edit `/etc/asterisk/rtp.conf`:

```ini
[general]
rtpstart=10000
rtpend=20000
strictrtp=yes
icesupport=yes
stunaddr=stun.l.google.com:19302
```

### Step 7: Set File Permissions

```bash
chown -R asterisk:asterisk /etc/asterisk
chmod 640 /etc/asterisk/pjsip.conf
```

---

## Testing Your Setup

### 1. **Start Asterisk**

```bash
asterisk -cvvv
```

The `-cvvv` flags mean:
- `-c` = Console mode (foreground)
- `-vvv` = Very verbose (3 levels of verbosity)

### 2. **Check SIP Registration**

In Asterisk console:

```
pjsip show registrations
```

You should see:
```
trunk-provider/sip:YOUR_USERNAME@sip.yourprovider.com    Registered
```

### 3. **Check Endpoints**

```
pjsip show endpoints
```

Should show your trunk-provider endpoint as "Available" or "Unknown"

### 4. **Make a Test Call**

From the Asterisk console:

```
channel originate PJSIP/+12125551234@trunk-provider application Playback hello-world
```

This will call the number and play a sound file when answered.

### 5. **Monitor Real-time**

In separate terminal windows:

```bash
# Terminal 1 - Watch SIP traffic
asterisk -rx "pjsip set logger on"

# Terminal 2 - Watch dialplan execution
asterisk -rx "dialplan set debug on"

# Terminal 3 - Full verbose logging
tail -f /var/log/asterisk/full
```

---

## Example Provider-Specific Configurations

### **Twilio Configuration**

```ini
[trunk-twilio]
type=registration
transport=transport-udp
outbound_auth=trunk-twilio-auth
server_uri=sip:yoursubdomain.pstn.twilio.com
client_uri=sip:yoursubdomain.pstn.twilio.com
retry_interval=60

[trunk-twilio-auth]
type=auth
auth_type=userpass
username=YOUR_SIP_USERNAME
password=YOUR_SIP_PASSWORD

[trunk-twilio]
type=endpoint
transport=transport-udp
context=from-trunk
disallow=all
allow=ulaw
allow=alaw
outbound_auth=trunk-twilio-auth
aors=trunk-twilio
from_domain=yoursubdomain.pstn.twilio.com

[trunk-twilio]
type=aor
contact=sip:yoursubdomain.pstn.twilio.com

[trunk-twilio]
type=identify
endpoint=trunk-twilio
match=54.172.60.0/23
match=54.244.51.0/24
```

### **VoIP.ms Configuration**

```ini
[trunk-voipms]
type=registration
transport=transport-udp
outbound_auth=trunk-voipms-auth
server_uri=sip:atlanta.voip.ms
client_uri=sip:YOUR_ACCOUNT@atlanta.voip.ms
retry_interval=60

[trunk-voipms-auth]
type=auth
auth_type=userpass
username=YOUR_ACCOUNT
password=YOUR_PASSWORD

[trunk-voipms]
type=endpoint
transport=transport-udp
context=from-trunk
disallow=all
allow=ulaw
allow=alaw
outbound_auth=trunk-voipms-auth
aors=trunk-voipms

[trunk-voipms]
type=aor
contact=sip:atlanta.voip.ms

[trunk-voipms]
type=identify
endpoint=trunk-voipms
match=atlanta.voip.ms
```

---

## Troubleshooting

### Common Issues and Solutions

#### 1. **Registration Failed**

**Symptoms:**
```
pjsip show registrations
# Shows: Unregistered or Rejected
```

**Solutions:**
- Verify username/password
- Check network connectivity: `ping sip.provider.com`
- Verify provider's SIP server address
- Check firewall/NAT settings
- Review logs: `tail -f /var/log/asterisk/full`

#### 2. **One-Way Audio**

**Symptoms:** You can hear caller, but they can't hear you (or vice versa)

**Solutions:**
- Configure NAT settings in pjsip.conf
- Set `external_media_address` and `external_signaling_address`
- Forward UDP ports 10000-20000
- Enable STUN: `stunaddr=stun.l.google.com:19302` in rtp.conf
- Check codec compatibility

#### 3. **Calls Not Connecting**

**Symptoms:** Calls fail immediately or timeout

**Solutions:**
- Verify dialplan syntax: `dialplan reload` then `dialplan show from-internal`
- Check endpoint status: `pjsip show endpoints`
- Monitor real-time: `pjsip set logger on`
- Verify DID number format matches what provider sends

#### 4. **No Audio/Codec Issues**

**Symptoms:** Call connects but no audio

**Solutions:**
- Check codec compatibility: Both sides must support same codec
- Verify RTP ports are open: UDP 10000-20000
- Check `allow=` directives in pjsip.conf
- Test with simple codec like ulaw first

#### 5. **Asterisk Won't Start in Termux**

**Symptoms:** Asterisk crashes or won't start

**Solutions:**
```bash
# Check for conflicts
ps aux | grep asterisk
# Kill old processes if needed

# Test configuration
asterisk -c -vvv

# Check permissions
ls -la /var/run/asterisk
chown -R asterisk:asterisk /var/run/asterisk
```

---

## Security Best Practices

### 1. **Secure Your SIP Configuration**

```bash
# Protect sensitive files
chmod 640 /etc/asterisk/pjsip.conf
chmod 640 /etc/asterisk/sip.conf
chown asterisk:asterisk /etc/asterisk/*.conf
```

### 2. **Use Strong Passwords**

- Minimum 16 characters
- Mix of letters, numbers, symbols
- Different passwords for each extension

### 3. **Fail2ban for Brute Force Protection**

```bash
apt-get install fail2ban

# Configure fail2ban for Asterisk
cat > /etc/fail2ban/jail.d/asterisk.conf << 'EOF'
[asterisk]
enabled = true
port = 5060,5061
filter = asterisk
logpath = /var/log/asterisk/full
maxretry = 3
bantime = 86400
EOF

systemctl restart fail2ban
```

### 4. **Limit Context Access**

In dialplan, separate contexts:
- `from-trunk` - Only for incoming calls
- `from-internal` - For authenticated users only
- Never allow direct access from trunk to internal resources

---

## Quick Start Commands

```bash
# Start Asterisk
asterisk -c

# Connect to running Asterisk
asterisk -r

# Reload configuration
asterisk -rx "core reload"

# Reload dialplan only
asterisk -rx "dialplan reload"

# Reload PJSIP
asterisk -rx "module reload res_pjsip.so"

# Check status
asterisk -rx "core show channels"
asterisk -rx "pjsip show registrations"
asterisk -rx "pjsip show endpoints"

# Stop Asterisk
asterisk -rx "core stop now"
```

---

## Additional Resources

### Official Documentation
- Asterisk Wiki: https://wiki.asterisk.org
- PJSIP Configuration: https://wiki.asterisk.org/wiki/display/AST/Configuring+res_pjsip
- Dialplan: https://wiki.asterisk.org/wiki/display/AST/Dialplan

### Community
- Asterisk Community: https://community.asterisk.org
- IRC: #asterisk on irc.freenode.net
- Stack Overflow: Tag [asterisk]

### Books
- "Asterisk: The Definitive Guide" by Meggelen, Madsen, and Smith
- "Asterisk Cookbook" by O'Reilly

---

## Summary Checklist

- [ ] Sign up for SIP trunk provider account
- [ ] Obtain SIP credentials (username, password, server)
- [ ] Get DID phone number
- [ ] Configure network (port forwarding, DDNS if needed)
- [ ] Configure /etc/asterisk/pjsip.conf with trunk details
- [ ] Configure /etc/asterisk/extensions.conf with dialplan
- [ ] Configure /etc/asterisk/rtp.conf for media
- [ ] Start Asterisk and check registration
- [ ] Test inbound call (have someone call your DID)
- [ ] Test outbound call (originate from console)
- [ ] Configure SIP phones/softphones (optional)
- [ ] Set up logging and monitoring
- [ ] Implement security measures (fail2ban, strong passwords)
- [ ] Document your configuration for future reference

---

**Need Help?**

Check the Asterisk logs:
```bash
tail -f /var/log/asterisk/full
```

Enable debug mode:
```bash
asterisk -rx "core set debug 5"
asterisk -rx "pjsip set logger on"
```

Good luck with your Asterisk setup! 🚀📞
