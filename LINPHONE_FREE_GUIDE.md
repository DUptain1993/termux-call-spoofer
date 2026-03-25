# Complete Guide: Free Asterisk PBX with Linphone
## No SIP Trunk Required - 100% Free & Open Source

---

## Table of Contents
1. [Introduction - Free PBX Overview](#introduction)
2. [What You Can Do Without a Trunk Provider](#what-you-can-do)
3. [Free Alternatives to Paid Trunks](#free-alternatives)
4. [Setting Up Asterisk for Linphone](#asterisk-setup)
5. [Linphone Configuration](#linphone-configuration)
6. [Caller ID Control](#caller-id-control)
7. [Advanced Features](#advanced-features)
8. [Troubleshooting](#troubleshooting)

---

## Introduction

**Good News:** You can run a fully functional Asterisk PBX system **completely free** without any paid SIP trunk provider!

### What This Guide Covers:
- Creating your own private phone network
- Connecting Linphone clients (Android/iOS/Desktop) to your Asterisk
- Making free calls between your devices
- Setting caller ID information
- Advanced PBX features (voicemail, IVR, call forwarding, etc.)
- Free ways to connect to the outside world (optional)

### What You Need:
- Your Asterisk server (already installed ✅)
- Linphone app (free) on Android, iOS, or Desktop
- Network connectivity between devices

---

## What You Can Do Without a Trunk Provider

### ✅ **Internal Features (100% Free):**

1. **Multiple Extensions**
   - Create unlimited SIP extensions (phone numbers)
   - Connect multiple Linphone devices
   - Each person gets their own extension (101, 102, 103, etc.)

2. **Inter-Extension Calling**
   - Free calls between all your Linphone clients
   - No limits on call duration
   - HD audio quality (Opus codec)

3. **Advanced PBX Features**
   - Voicemail for each extension
   - Call forwarding
   - Call transfer
   - Conference calling
   - Music on hold
   - IVR (Interactive Voice Response) menus
   - Call queues
   - Ring groups

4. **Recording and Monitoring**
   - Call recording
   - Call detail records (CDR)
   - Real-time monitoring

### ❌ **What You Can't Do (Without Trunk/Paid Service):**
- Call regular phone numbers (landlines/mobile PSTN)
- Receive calls from regular phone numbers
- SMS/text messaging to regular phones

---

## Free Alternatives to Paid Trunks

### Option 1: **Peer-to-Peer SIP Calling (Completely Free)**

Connect directly to other Asterisk/SIP users worldwide:

**Free SIP URIs:**
- Call other SIP users: `sip:username@domain.com`
- Example: `sip:friend@sip.linphone.org`
- No registration needed for outbound

**How it works:**
```
Your Linphone → Your Asterisk → Internet → Their SIP Server → Their Device
```

### Option 2: **Google Voice (Free for US/Canada)**

**IMPORTANT:** Google Voice integration is complex and Google has limited free calling.

**What you get:**
- Free US/Canada calling
- Free SMS
- Free phone number

**Limitations:**
- Requires Google account
- Configuration is complex (uses XMPP, not SIP)
- Google may disable accounts that violate ToS

### Option 3: **Free Tier SIP Providers**

Some providers offer limited free calling:

1. **Linphone.org Free SIP Service**
   - Free SIP account: `sip:yourname@sip.linphone.org`
   - Free calls to other Linphone users
   - No PSTN calling (can't call regular phones)

2. **Antisip.com** (Historical)
   - Was free, now mostly deprecated
   - Limited functionality

### Option 4: **SIP Federation (Advanced)**

Connect your Asterisk to other Asterisk servers:
- Family/friends with Asterisk setups
- Community SIP networks
- Free university/research networks

---

## Setting Up Asterisk for Linphone

### Step 1: Configure PJSIP for Local Network

Edit `/etc/asterisk/pjsip.conf`:

```ini
;==============================================================================
; TRANSPORT
;==============================================================================

[transport-udp]
type=transport
protocol=udp
bind=0.0.0.0:5060
; If you want to access from outside your network, set your public IP:
;external_media_address=YOUR_PUBLIC_IP
;external_signaling_address=YOUR_PUBLIC_IP

[transport-tcp]
type=transport
protocol=tcp
bind=0.0.0.0:5060

;==============================================================================
; TEMPLATES (for easier configuration)
;==============================================================================

[endpoint-basic](!)
type=endpoint
transport=transport-udp
context=from-internal
disallow=all
allow=opus           ; Best quality
allow=ulaw           ; Compatibility
allow=alaw
allow=gsm
direct_media=no      ; Keep media through Asterisk for recording
rtp_symmetric=yes
force_rport=yes
rewrite_contact=yes  ; Important for NAT
ice_support=yes

[auth-userpass](!)
type=auth
auth_type=userpass

[aor-single](!)
type=aor
max_contacts=5
remove_existing=yes

;==============================================================================
; EXTENSION 101 - First Linphone Client
;==============================================================================

[101](endpoint-basic)
auth=auth101
aors=101
callerid="Alice" <101>

[auth101](auth-userpass)
username=101
password=SecurePassword101!

[101](aor-single)
mailboxes=101@default

;==============================================================================
; EXTENSION 102 - Second Linphone Client
;==============================================================================

[102](endpoint-basic)
auth=auth102
aors=102
callerid="Bob" <102>

[auth102](auth-userpass)
username=102
password=SecurePassword102!

[102](aor-single)
mailboxes=102@default

;==============================================================================
; EXTENSION 103 - Third Linphone Client
;==============================================================================

[103](endpoint-basic)
auth=auth103
aors=103
callerid="Charlie" <103>

[auth103](auth-userpass)
username=103
password=SecurePassword103!

[103](aor-single)
mailboxes=103@default

;==============================================================================
; Add more extensions as needed (104, 105, 106, etc.)
;==============================================================================
```

### Step 2: Configure Dialplan

Edit `/etc/asterisk/extensions.conf`:

```ini
[general]
static=yes
writeprotect=no

[globals]
; Voicemail settings
VM_PREFIX=*98

;==============================================================================
; INTERNAL CONTEXT - For registered Linphone users
;==============================================================================

[from-internal]

;----- Direct Extension Dialing -----
; Dial 3-digit extensions (100-999)
exten => _1XX,1,NoOp(Calling extension ${EXTEN})
 same => n,Dial(PJSIP/${EXTEN},30)
 same => n,GotoIf($["${DIALSTATUS}" = "BUSY"]?busy:unavail)
 same => n(unavail),VoiceMail(${EXTEN}@default,u)
 same => n,Hangup()
 same => n(busy),VoiceMail(${EXTEN}@default,b)
 same => n,Hangup()

;----- Voicemail Access -----
; Dial *98 to check your voicemail
exten => *98,1,NoOp(Voicemail access)
 same => n,VoiceMailMain(${CALLERID(num)}@default)
 same => n,Hangup()

; Dial *98101 to check extension 101's voicemail
exten => _*98XXX,1,NoOp(Voicemail access for ${EXTEN:3})
 same => n,VoiceMailMain(${EXTEN:3}@default)
 same => n,Hangup()

;----- Feature Codes -----
; Echo test
exten => *43,1,NoOp(Echo test)
 same => n,Answer()
 same => n,Playback(demo-echotest)
 same => n,Echo()
 same => n,Hangup()

; Speaking clock
exten => *44,1,NoOp(Speaking clock)
 same => n,Answer()
 same => n,SayUnixTime()
 same => n,Hangup()

; Call parking
exten => *70,1,NoOp(Park call)
 same => n,Park()

; Retrieve parked call
exten => _*71XX,1,NoOp(Retrieve parked call)
 same => n,ParkedCall(${EXTEN:3})

;----- Conference Room -----
exten => 9999,1,NoOp(Conference room)
 same => n,Answer()
 same => n,ConfBridge(1)
 same => n,Hangup()

;----- Test Extensions -----
exten => 500,1,NoOp(Playback test)
 same => n,Answer()
 same => n,Playback(hello-world)
 same => n,Playback(demo-congrats)
 same => n,Hangup()

exten => 501,1,NoOp(Music on hold test)
 same => n,Answer()
 same => n,MusicOnHold()
 same => n,Hangup()

;----- Speed Dials / Phone Book -----
exten => 800,1,Goto(from-internal,101,1)  ; Speed dial to Alice
exten => 801,1,Goto(from-internal,102,1)  ; Speed dial to Bob

;----- SIP URI Calling (Call anyone on the internet) -----
; Example: Dial 1-555-2368 to call sip:1-555-2368@sip.example.com
exten => _X.,1,NoOp(SIP URI calling: ${EXTEN})
 same => n,Set(CALLERID(num)=${CALLERID(num)})
 same => n,Dial(PJSIP/${EXTEN}@sip-uri-endpoint,60)
 same => n,Hangup()

;==============================================================================
; EXTERNAL CONTEXT - For incoming calls from internet
;==============================================================================

[from-external]
; Only allow if you have firewall configured
; Be very restrictive here!

exten => _X.,1,NoOp(External call from ${CALLERID(all)})
 same => n,Goto(incoming-handler,s,1)

;==============================================================================
; INCOMING HANDLER
;==============================================================================

[incoming-handler]
exten => s,1,NoOp(Incoming call processing)
 same => n,Answer()
 same => n,Playback(welcome)
 same => n,Goto(from-internal,101,1)  ; Ring extension 101

;==============================================================================
; VOICEMAIL CONTEXT
;==============================================================================

[from-voicemail]
; This context is for voicemail prompts only
include => from-internal
```

### Step 3: Configure Voicemail

Edit `/etc/asterisk/voicemail.conf`:

```ini
[general]
format=wav49|gsm|wav
serveremail=asterisk@localhost
attach=yes
maxsilence=10
silencethreshold=128
maxlogins=3

[default]
101 => 1234,Alice,alice@email.com
102 => 1234,Bob,bob@email.com  
103 => 1234,Charlie,charlie@email.com
```

### Step 4: Configure Conferencing (Optional)

Edit `/etc/asterisk/confbridge.conf`:

```ini
[general]

[default_bridge]
type=bridge
video_mode=follow_talker

[default_user]
type=user
marked=no
dsp_drop_silence=yes
```

### Step 5: Set Permissions

```bash
chown -R asterisk:asterisk /etc/asterisk/
chmod 640 /etc/asterisk/pjsip.conf
chmod 640 /etc/asterisk/voicemail.conf
```

### Step 6: Restart Asterisk

```bash
asterisk -rx "core restart now"
# Or if not running:
asterisk -c
```

---

## Linphone Configuration

### Installing Linphone

**Android:**
```
Google Play Store → Search "Linphone" → Install
```

**iOS:**
```
App Store → Search "Linphone" → Install
```

**Desktop (Linux/Windows/Mac):**
```
https://www.linphone.org/technical-corner/linphone/downloads
```

### Configuring Linphone - Step by Step

#### Method 1: Using Assistant (Easiest)

1. **Open Linphone**
2. **Select "Use SIP Account"**
3. **Select "Advanced" or "Manual Configuration"**
4. **Enter Details:**

```
Username: 101
Password: SecurePassword101!
Domain: YOUR_ASTERISK_IP_OR_HOSTNAME
Transport: UDP (or TCP if you configured it)
```

**Example:**
```
Username: 101
Password: SecurePassword101!
Domain: 192.168.1.100
Display Name: Alice
```

5. **Advanced Settings:**
   - **Proxy:** `sip:192.168.1.100:5060`
   - **Outbound Proxy:** Leave empty (or same as proxy)
   - **Enable ICE:** Yes
   - **Enable STUN:** Optional
   - **Expire Time:** 600

#### Method 2: Manual Configuration File

**On Android:** 
1. Go to Settings → Advanced → Config File
2. Edit the configuration:

```ini
[sip]
sip_port=5060
register_only_when_network_is_up=1
auto_answer_enabled=0

[proxy_0]
reg_proxy=sip:192.168.1.100:5060
reg_identity=sip:101@192.168.1.100
reg_expires=600
realm=asterisk
quality_reporting_enabled=0
quality_reporting_interval=0
publish_expires=-1

[auth_info_0]
username=101
userid=101
realm=asterisk
passwd=SecurePassword101!
```

Replace `192.168.1.100` with your Asterisk server IP.

### Finding Your Asterisk IP Address

**On Termux/Proot:**
```bash
# Internal network IP
ip addr show | grep "inet " | grep -v 127.0.0.1

# Public IP (if accessible from internet)
curl ifconfig.me
```

### Testing the Connection

1. **Check Linphone Status:**
   - Look for green "Connected" or "Registered" indicator
   - Should show your SIP identity: `sip:101@192.168.1.100`

2. **Check from Asterisk Console:**
```bash
asterisk -rx "pjsip show endpoints"
```

Should show:
```
101          Unavailable   0 of 5
             (or "Avail" if Linphone is connected)
```

3. **Make Test Call:**
   - From Linphone, dial `500` (playback test)
   - Should hear "Hello World" message

---

## Caller ID Control

### Understanding Caller ID in Your System

**Good News:** You have **FULL CONTROL** over caller ID within your Asterisk system!

### Legitimate Use Cases:

1. **Internal Extensions:** Set friendly names for each extension
2. **Call Forwarding:** Preserve original caller when forwarding
3. **External Gateway:** Set your official caller ID when calling out
4. **Testing:** Test how your system handles different caller IDs

### Legal Notice:

⚠️ **IMPORTANT LEGAL INFORMATION:**
- **Within your own PBX:** You can set any caller ID you want
- **Calls to PSTN (regular phones):** Spoofing caller ID is **ILLEGAL** in most countries
- **USA:** TRACED Act makes caller ID spoofing a federal crime
- **Legitimate use only:** Only set caller ID to numbers you own/control

### How Caller ID Works in Your Setup:

#### 1. **Default Caller ID (Set in pjsip.conf)**

```ini
[101](endpoint-basic)
auth=auth101
aors=101
callerid="Alice Smith" <101>  ; Default caller ID for extension 101
```

This sets:
- **Display Name:** "Alice Smith"
- **Number:** 101

#### 2. **Dynamic Caller ID (Set in Dialplan)**

Edit `/etc/asterisk/extensions.conf`:

```ini
[from-internal]

; Set custom caller ID before dialing
exten => _1XX,1,NoOp(Calling ${EXTEN})
 same => n,Set(CALLERID(name)=My Custom Name)
 same => n,Set(CALLERID(num)=101)
 same => n,Dial(PJSIP/${EXTEN},30)
 same => n,Hangup()

; Example: Call with different caller ID based on destination
exten => 102,1,NoOp(Calling Bob)
 same => n,Set(CALLERID(all)="VIP Caller" <9999>)
 same => n,Dial(PJSIP/102,30)
 same => n,Hangup()
```

#### 3. **Caller ID from Linphone**

In Linphone settings:
1. Go to **Account Settings**
2. Find **Display Name**
3. Change to whatever you want

**Note:** Asterisk can override this with dialplan rules.

#### 4. **Advanced Caller ID Manipulation**

```ini
[from-internal]

; Extract and modify caller ID
exten => _1XX,1,NoOp(Original CID: ${CALLERID(all)})
 same => n,Set(ORIG_CID=${CALLERID(num)})
 same => n,Set(CALLERID(name)=Extension ${ORIG_CID})
 same => n,Set(CALLERID(num)=${ORIG_CID})
 same => n,Dial(PJSIP/${EXTEN},30)
 same => n,Hangup()

; Set caller ID based on time of day
exten => _1XX,1,NoOp(Time-based caller ID)
 same => n,GotoIfTime(9:00-17:00,mon-fri,*,*?business)
 same => n,Set(CALLERID(name)=After Hours)
 same => n,Goto(dial)
 same => n(business),Set(CALLERID(name)=Business Hours)
 same => n(dial),Dial(PJSIP/${EXTEN},30)
 same => n,Hangup()

; Anonymous calling (hide caller ID)
exten => *67,1,NoOp(Anonymous call)
 same => n,Read(DEST,dial-number,3)
 same => n,Set(CALLERID(all)=Anonymous <anonymous>)
 same => n,Set(CALLERID(pres)=prohib_passed_screen)
 same => n,Dial(PJSIP/${DEST},30)
 same => n,Hangup()
```

#### 5. **Privacy Settings**

```ini
; Hide caller ID completely
exten => _1XX,1,Set(CALLERID(pres)=prohib)
 same => n,Dial(PJSIP/${EXTEN})

; Privacy options:
; allowed_not_screened
; allowed_passed_screen
; allowed_failed_screen
; allowed
; prohib_not_screened
; prohib_passed_screen
; prohib_failed_screen
; prohib
```

### Testing Caller ID

Create a test extension:

```ini
[from-internal]

; Show caller ID information
exten => 555,1,NoOp(=== Caller ID Test ===)
 same => n,NoOp(Full: ${CALLERID(all)})
 same => n,NoOp(Name: ${CALLERID(name)})
 same => n,NoOp(Number: ${CALLERID(num)})
 same => n,Answer()
 same => n,SayDigits(${CALLERID(num)})
 same => n,Hangup()
```

Call extension 555 from Linphone to hear your caller ID.

---

## Advanced Features

### 1. **Call Recording**

```ini
[from-internal]

; Record all calls automatically
exten => _1XX,1,NoOp(Recording call to ${EXTEN})
 same => n,Set(TIMESTAMP=${STRFTIME(${EPOCH},,%Y%m%d-%H%M%S)})
 same => n,MixMonitor(/var/spool/asterisk/monitor/${CALLERID(num)}-${EXTEN}-${TIMESTAMP}.wav)
 same => n,Dial(PJSIP/${EXTEN},30)
 same => n,StopMixMonitor()
 same => n,Hangup()

; On-demand recording (press *1 during call)
exten => _1XX,1,NoOp(Call with on-demand recording)
 same => n,Set(DYNAMIC_FEATURES=automon)
 same => n,Dial(PJSIP/${EXTEN},30)
 same => n,Hangup()
```

Configure in `/etc/asterisk/features.conf`:
```ini
[featuremap]
automon => *1
```

### 2. **IVR Menu (Auto-Attendant)**

```ini
[from-internal]

exten => 1000,1,NoOp(IVR Menu)
 same => n,Answer()
 same => n,Background(custom/welcome)  ; "Thank you for calling"
 same => n(menu),Background(custom/menu)  ; "Press 1 for sales, 2 for support"
 same => n,WaitExten(5)
 same => n,Goto(menu)

exten => 1,1,NoOp(Sales selected)
 same => n,Goto(from-internal,101,1)

exten => 2,1,NoOp(Support selected)
 same => n,Goto(from-internal,102,1)

exten => i,1,Playback(invalid)
 same => n,Goto(from-internal,1000,menu)

exten => t,1,Playback(goodbye)
 same => n,Hangup()
```

### 3. **Call Forwarding**

```ini
[from-internal]

; Call forward on busy/no answer
exten => _1XX,1,NoOp(Calling ${EXTEN})
 same => n,Dial(PJSIP/${EXTEN},20)
 same => n,GotoIf($["${DIALSTATUS}" = "NOANSWER"]?forward)
 same => n,GotoIf($["${DIALSTATUS}" = "BUSY"]?forward)
 same => n,Hangup()
 same => n(forward),Dial(PJSIP/101,20)  ; Forward to extension 101
 same => n,Hangup()

; Call forward always
exten => 103,1,NoOp(Always forward to voicemail)
 same => n,VoiceMail(103@default,su)
 same => n,Hangup()
```

### 4. **Ring Groups**

```ini
[from-internal]

; Ring multiple extensions simultaneously
exten => 200,1,NoOp(Ring group - All phones)
 same => n,Dial(PJSIP/101&PJSIP/102&PJSIP/103,30)
 same => n,VoiceMail(200@default,u)
 same => n,Hangup()

; Ring in sequence
exten => 201,1,NoOp(Hunt group)
 same => n,Dial(PJSIP/101,10)
 same => n,Dial(PJSIP/102,10)
 same => n,Dial(PJSIP/103,10)
 same => n,VoiceMail(200@default,u)
 same => n,Hangup()
```

### 5. **DND (Do Not Disturb)**

```ini
[from-internal]

; Enable DND for your extension
exten => *76,1,NoOp(Enable DND)
 same => n,Set(DB(DND/${CALLERID(num)})=YES)
 same => n,Answer()
 same => n,Playback(do-not-disturb)
 same => n,Playback(activated)
 same => n,Hangup()

; Disable DND
exten => *77,1,NoOp(Disable DND)
 same => n,DBdel(DND/${CALLERID(num)})
 same => n,Answer()
 same => n,Playback(do-not-disturb)
 same => n,Playback(de-activated)
 same => n,Hangup()

; Check DND before dialing
exten => _1XX,1,NoOp(Checking DND for ${EXTEN})
 same => n,GotoIf($["${DB_EXISTS(DND/${EXTEN})}" = "1"]?dnd)
 same => n,Dial(PJSIP/${EXTEN},30)
 same => n,Hangup()
 same => n(dnd),VoiceMail(${EXTEN}@default,su)
 same => n,Hangup()
```

---

## Complete Testing Guide

### Test 1: Basic Extension to Extension Call

1. **Configure 2 Linphone clients:**
   - Device 1: Extension 101 (Alice)
   - Device 2: Extension 102 (Bob)

2. **From Alice's device, dial:** `102`

3. **Expected:** Bob's device rings, both can talk

### Test 2: Voicemail

1. **Call extension 102 but don't answer**
2. **Wait 30 seconds** (goes to voicemail)
3. **Leave a message**
4. **From extension 102, dial:** `*98`
5. **Enter password:** `1234`
6. **Expected:** Hear the voicemail message

### Test 3: Conference Call

1. **From any extension, dial:** `9999`
2. **From another extension, also dial:** `9999`
3. **Expected:** Both parties in conference, can all hear each other

### Test 4: Echo Test

1. **Dial:** `*43`
2. **Speak into microphone**
3. **Expected:** Hear your own voice echoed back

### Test 5: Caller ID

1. **From Linphone, dial:** `555`
2. **Expected:** Hear your caller ID number spoken back

---

## Troubleshooting

### Linphone Won't Register

**Check 1: Asterisk is running**
```bash
asterisk -rx "core show version"
```

**Check 2: Port is listening**
```bash
netstat -ln | grep 5060
```

**Check 3: Firewall**
```bash
# On Termux, usually not an issue
# On desktop Linux:
sudo ufw allow 5060/udp
sudo ufw allow 10000:20000/udp
```

**Check 4: Credentials**
- Double-check username/password
- Check /var/log/asterisk/full for errors

**Check 5: IP Address**
```bash
# Verify your Asterisk IP
ip addr show
```

### Can't Hear Audio (One-Way or No Audio)

**Solution 1: Check RTP ports**

Edit `/etc/asterisk/rtp.conf`:
```ini
[general]
rtpstart=10000
rtpend=20000
```

Restart Asterisk:
```bash
asterisk -rx "core restart now"
```

**Solution 2: Direct media**

In `/etc/asterisk/pjsip.conf`, ensure:
```ini
direct_media=no
```

**Solution 3: NAT settings**

Add to endpoint configuration:
```ini
rtp_symmetric=yes
force_rport=yes
rewrite_contact=yes
```

### Calls Drop After 30 Seconds

**Solution:** Session timers issue

Add to endpoints:
```ini
timers=no
```

Or increase session timer:
```ini
timers_sess_expires=1800
```

### Can't Access from Outside Network

**Solution 1: Port forwarding**

Forward these ports to your Asterisk server:
- UDP 5060 (SIP)
- UDP 10000-20000 (RTP)

**Solution 2: Use STUN**

In pjsip.conf:
```ini
[transport-udp]
type=transport
protocol=udp
bind=0.0.0.0:5060
external_media_address=YOUR_PUBLIC_IP
external_signaling_address=YOUR_PUBLIC_IP
```

In rtp.conf:
```ini
[general]
stunaddr=stun.l.google.com:19302
```

**Solution 3: VPN**

Use a VPN like:
- WireGuard
- OpenVPN
- Tailscale (easiest)

---

## Summary: What You Get for Free

### ✅ **Included (Free):**
- Unlimited extensions (phone numbers)
- Unlimited calls between your devices
- Voicemail
- Call recording
- Conference calling
- IVR menus
- Call forwarding
- Call transfer
- Music on hold
- Full caller ID control within your network
- All Asterisk PBX features

### 💰 **Costs Money (Optional):**
- Calling regular phone numbers (PSTN)
- Receiving calls from regular phones
- SMS/Text messaging
- DID (public phone number)

### 🎯 **Perfect For:**
- Internal office communication
- Family communication across devices
- Testing/learning VoIP
- Home automation integration
- Development/testing
- Private encrypted calling

---

## Next Steps

1. **Add more extensions** - Create as many as you need
2. **Customize voicemail greetings** - Record personal messages
3. **Set up IVR** - Create professional auto-attendant
4. **Enable encryption** - Add TLS/SRTP for secure calls
5. **Web interface** - Install FreePBX for GUI management
6. **Integration** - Connect to home automation (Home Assistant, etc.)

---

**You now have a complete, free, private phone system!** 📞🎉

No monthly fees, no per-minute charges, just free calling between all your devices.
