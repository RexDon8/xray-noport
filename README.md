# xray-noport

![xray-noport banner](assets/banner.svg)

![How it works](assets/architecture.svg)

Lightweight Xray-core setup for beginners: VMess + VLESS + Trojan over
WebSocket, no panel. Built for cheap or container VPS where systemd and
public ports may not exist. The front door is a Cloudflare Tunnel, so
your VPS does not need public port 80 or 443.

What you get at the end: three links (VMess, VLESS, Trojan) that work in
NekoBox or v2rayNG on Android.

Total cost: your VPS only. Domain, Cloudflare, and tunnel are free.

## Before you start

You need:

1. A Linux VPS with root SSH login (Ubuntu 22.04 or similar).
2. An email address you control. Gmail works well.
3. About 30 minutes.

Words used in this guide:

- **Domain**: your address on the internet, for example `myname.cc.cd`.
- **Nameserver**: the service that answers "where is this domain".
  We will move this job from DNSHE to Cloudflare.
- **Tunnel**: Cloudflare connects to your VPS from inside, so visitors
  reach your VPS through Cloudflare even with no open ports.
- **Xray**: the proxy software. VMess, VLESS, and Trojan are three
  protocol options inside it. You can use any one of them.


## Connecting to your VPS from your device

Your VPS seller gives you four things: an IP address or hostname, an
SSH port (often not 22, for example 58296), a username (usually
`root`), and a password. Keep them together. Every method below asks
for the same four things.

### Android phone

1. Install **Termux** from F-Droid or Google Play. Termux is a
   terminal app. The F-Droid version is updated more often.
2. Open Termux and install SSH once:
   ```
   pkg update && pkg install openssh
   ```
3. Connect (replace with your own IP, port, and username):
   ```
   ssh root@YOUR_VPS_IP -p YOUR_SSH_PORT
   ```
4. First time, it asks if you trust the host fingerprint. Type
   `yes` and press Enter.
5. Type your password and press Enter. Nothing shows while typing.
   That is normal, the password is hidden.
6. You are in when the prompt changes, for example `root@vps:~#`.

Other Android SSH apps with buttons instead of typing: **JuiceSSH**
or **ConnectBot**. Add a connection, fill in address, port, username,
and password, then tap connect.

Tip for phones: long commands are painful to type. Copy commands from
this README and paste with a long press in Termux. Or do the install
steps from a computer once, then use the phone only for checks.

### Windows

Windows 10 and 11 already include SSH. No extra install needed.

1. Press the Windows key, type `PowerShell`, press Enter.
2. Connect:
   ```
   ssh root@YOUR_VPS_IP -p YOUR_SSH_PORT
   ```
3. Type `yes` at the fingerprint question the first time.
4. Type your password. Nothing shows while typing. Press Enter.

If PowerShell says `ssh` is not recognized, install it: Settings,
Apps, Optional features, Add a feature, **OpenSSH Client**.

Prefer a window with saved connections? Install **PuTTY**:
1. Open PuTTY. In **Host Name** type your VPS IP.
2. In **Port** type your SSH port. Connection type: SSH.
3. Click **Open**, accept the fingerprint, log in as `root` with
   your password.
4. To save it for next time, type a name under **Saved Sessions**
   and click **Save** before opening.

### Linux and macOS

SSH is built in.

1. Open a terminal: Ctrl+Alt+T on most Linux, Terminal app on macOS.
2. Connect:
   ```
   ssh root@YOUR_VPS_IP -p YOUR_SSH_PORT
   ```
3. Type `yes` the first time, then your password.

### Copying this project to the VPS

Easiest way, no file transfer tool needed. On the VPS, download the
project from GitHub (replace with the real repo address):

```
apt-get update && apt-get install -y git
git clone https://github.com/YOURNAME/xray-noport.git
cd xray-noport
```

Other ways:

- **From Windows PowerShell, Linux, macOS, or Termux** (run this on
  your own device, not on the VPS):
  ```
  scp -P YOUR_SSH_PORT -r xray-noport-public root@YOUR_VPS_IP:/root/
  ```
  Note the capital `-P` for scp. Small `-p` is for ssh.
- **WinSCP on Windows**: graphical file manager. New session, file
  protocol SFTP, host name, port, username, password, Login. Then
  drag the project folder from your computer to `/root/` on the VPS.

### SSH keys (optional, recommended later)

Password login works, but keys are safer and faster.

1. On your own device, create a key once:
   ```
   ssh-keygen -t ed25519
   ```
   Press Enter for default location. A passphrase is optional.
2. Copy the public key to the VPS:
   ```
   ssh-copy-id -p YOUR_SSH_PORT root@YOUR_VPS_IP
   ```
   On Windows PowerShell without ssh-copy-id, show the key with
   `type $env:USERPROFILE\.ssh\id_ed25519.pub`, then paste that line
   into `/root/.ssh/authorized_keys` on the VPS.
3. Test a new login. It should not ask for the VPS password.
4. Only after key login works, consider turning off password login
   in `/etc/ssh/sshd_config` (`PasswordAuthentication no`) and
   restarting SSH. Do not do this before testing the key, or you
   can lock yourself out.

### Common SSH problems

- **Connection timed out**: wrong IP or port, VPS off, or your
  network blocks the port. Recheck the seller details first.
- **Connection refused**: SSH service not running on that port.
  Ask the seller, or check from their panel or bot menu.
- **Permission denied**: wrong username or password. Passwords are
  case sensitive. Also check Caps Lock.
- **Host key verification failed**: the VPS was reinstalled or the
  IP was reused. On your device run
  `ssh-keygen -R YOUR_VPS_IP` and connect again, but only if you
  know the VPS really changed.
- **Typing password shows nothing**: normal. Type it and press
  Enter.

## Step 1: Sign up for a free subdomain at DNSHE

1. Open https://my.dnshe.com and create an account.
   - Use a normal public email (Gmail, Outlook, Yahoo, and similar).
     Custom or temporary emails are often rejected.
   - If Gmail with dots or a plus sign is rejected, use the plain
     version of your address, for example `yourname@gmail.com`.
   - Pick a username and a strong password. Save them somewhere safe.
   - Enter the email verification code when asked.
2. Log in and open **Free Domains**, then **Register domain**.
3. Pick a root domain from the list, for example `cc.cd`.
   - Note: `de5.net` may not appear in the list. `cc.cd` works with
     Cloudflare and is a safe choice.
4. Type a prefix, for example `myname-x7k2p9`. A random looking prefix
   is better than a common word, because common words are taken.
5. Confirm registration. The domain is free for 1 year.
   - Write down the expiry date. Free renewal opens about 185 days
     after registration. Set a reminder so you do not lose it.
   - One free domain per person is the rule. You may be asked for
     real name verification in the Feature Center.

Your domain now looks like `myname-x7k2p9.cc.cd`. The rest of this guide
calls it `your.domain.example`. Replace it with your real domain.

## Step 2: Sign up for Cloudflare and add your domain

1. Open https://dash.cloudflare.com/sign-up and create a free account
   with the same email. Verify your email when the message arrives.
   Email verification matters: the tunnel step later fails without it.
2. Click **Add a domain** and enter your domain, for example
   `myname-x7k2p9.cc.cd`.
3. Choose the **Free** plan (0 dollars). Continue.
4. Cloudflare scans for DNS records. There will be none or very few.
   Continue. If it warns about a public suffix or no records, accept
   and continue.
5. Cloudflare shows two nameservers, for example:
   - `anastasia.ns.cloudflare.com`
   - `houston.ns.cloudflare.com`
   Yours will be different. Copy both exactly.

## Step 3: Point DNSHE nameservers to Cloudflare

1. Go back to https://my.dnshe.com and log in.
2. Open **Domains**, find your domain, click **Manage Domain**.
3. Open the **Nameservers** section.
4. Choose external or custom DNS, delete the old DNSHE nameservers,
   and add the two Cloudflare nameservers from Step 2.
5. Save. You should see a success message about records created.
6. Wait a few minutes. In Cloudflare, the domain status changes to
   **Active**. Sometimes it takes longer, up to a few hours.
   Do not continue until Cloudflare says Active.

## Step 4: Log in to your VPS and run the installer

1. Connect by SSH, for example:
   ```
   ssh root@YOUR_VPS_IP -p YOUR_SSH_PORT
   ```
2. Download or copy this project folder to the VPS, then enter it:
   ```
   cd xray-noport-public
   chmod +x install.sh
   ```
3. Run the installer with your domain:
   ```
   DOMAIN=your.domain.example ./install.sh
   ```
   The installer will:
   - install Nginx and tools
   - download Xray-core from the official GitHub and verify its
     checksum before installing
   - generate a fresh UUID and Trojan password for you only
   - write the Xray config and Nginx site
   - start Xray
   - save your three client links in `/root/xray-links.txt`
4. Check Xray is running:
   ```
   ps aux | grep xray
   ```

Paths used: VMess `/vmess`, VLESS `/vless`, Trojan `/trojan`.
Nginx on port 80 passes each path to Xray on localhost ports
10001, 10002, and 10003.

## Step 5: Create the Cloudflare Tunnel

Still on the VPS:

1. Log in to Cloudflare from the VPS:
   ```
   cloudflared tunnel login
   ```
   It prints a link. Open the link in your browser, log in to
   Cloudflare, select your domain, and click **Authorize**.
   If it says "please verify your email", verify first, then retry.
2. Create the tunnel:
   ```
   cloudflared tunnel create xray
   ```
   This prints a tunnel ID and creates a credentials file in
   `/root/.cloudflared/`.
3. Connect your domain to the tunnel:
   ```
   cloudflared tunnel route dns xray your.domain.example
   ```
4. Create the tunnel config file `/root/.cloudflared/config.yml`.
   Use `templates/cloudflared-config.yml` from this project and fill
   in your tunnel ID and domain. It should look like:
   ```yaml
   tunnel: YOUR_TUNNEL_ID
   credentials-file: /root/.cloudflared/YOUR_TUNNEL_ID.json
   loglevel: warn
   ingress:
     - hostname: your.domain.example
       service: http://127.0.0.1:80
     - service: http_status:404
   ```
5. Start the tunnel:
   ```
   /root/start-cloudflared.sh
   ```
6. Test in your browser: open `https://your.domain.example`.
   You should see the Nginx welcome page or a 404 page. Either one
   means the tunnel reaches your VPS. A Cloudflare error page means
   the tunnel or config is not right yet. Check the log:
   ```
   tail -20 /var/log/cloudflared-tunnel.log
   ```

## Step 6: Import links into NekoBox or v2rayNG

1. On the VPS, show your links:
   ```
   cat /root/xray-links.txt
   ```
2. Copy one link (VLESS is a good first test).
3. In NekoBox or v2rayNG, add a profile from clipboard or by
   scanning, then connect.
4. Open a website and check your IP, for example https://ip.wtf.
   It should show your VPS exit IP, not your home IP.

Settings inside each link, in case you type them by hand:

- Address: `your.domain.example`
- Port: `443`
- Transport: WebSocket (`ws`)
- Path: `/vless` or `/vmess` or `/trojan`
- TLS: on, SNI `your.domain.example`
- WS Host: `your.domain.example`
- ALPN: `http/1.1`, fingerprint: `chrome`


### Importing on Android (NekoBox)

1. Install **NekoBox** (Play Store or GitHub releases).
2. On the VPS run `cat /root/xray-links.txt` and copy one full line.
   Send it to your phone in a way only you can read, for example a
   note to yourself. Treat links like passwords.
3. In NekoBox tap **+**, then **Import from Clipboard**.
4. Tap the new profile to select it, then tap the big connect
   button at the bottom. Allow the VPN permission when Android asks.
5. Check https://ip.wtf in your browser. It should show the VPS IP.
6. Optional but useful: Settings, Per-App Proxy. You can exclude
   apps that must use your normal connection, for example banking
   apps or an AI app that rejects datacenter IPs.

### Importing on Android (v2rayNG)

1. Install **v2rayNG** (Play Store or GitHub releases).
2. Copy one link line from `/root/xray-links.txt`.
3. Tap **+**, then **Import config from Clipboard**.
4. Select the profile, tap the connect button, allow VPN permission.
5. Test with https://ip.wtf. Use the connection test in the app if
   a site does not load, and read the delay number: lower is better.

### Using it on Windows, Linux, or macOS

The same links work in desktop clients, for example **v2rayN** on
Windows or **NekoRay** on Linux and Windows. Import from clipboard
the same way, set it as the system proxy or TUN mode if the app
offers it, then test your IP in the browser.

### Which protocol should a beginner pick

- **VLESS**: lightest and fastest. Start here.
- **Trojan**: also simple, password based. Good backup profile.
- **VMess**: oldest of the three. Works, but no advantage today.
Import all three and keep the others as backup if one has trouble.

## Changing the address (bug host)

You can change only the **address** field in your client to another
host or IP, while SNI and WS Host stay `your.domain.example`.
The replacement address must resolve to a Cloudflare IP, because
Cloudflare is the door. An address that points somewhere else will
never reach your tunnel, even with correct SNI and Host.

Your internet provider sees only the first leg: your phone connecting
to the address on port 443 with SNI `your.domain.example`. It does not
see the exit node or the sites you open inside the tunnel.

## Keeping it running

- No systemd is assumed. Start scripts are `/root/start-xray.sh` and
  `/root/start-cloudflared.sh`, hooked into `/root/.bashrc`, so they
  restart when you log in by SSH.
- If links stop working, check in this order:
  1. Domain not expired at DNSHE, nameservers still Cloudflare.
  2. Cloudflare zone Active, tunnel record present and proxied.
  3. On VPS: `ps aux | grep -E "xray|cloudflared|nginx"`.
  4. Logs: `/var/log/xray/error.log`,
     `/var/log/cloudflared-tunnel.log`.
- Logging is error only by default. There is no access or browsing
  log. That is on purpose, for privacy and disk space.

## Security notes

- Credentials are generated per install. Never commit
  `/root/xray-links.txt`, the Xray config, or tunnel credentials
  to GitHub.
- Keep a private backup of your config and tunnel credentials
  offline, so you can redeploy on a new VPS with the same links.
- Change any VPS password you ever shared in chat. Prefer SSH keys.
- Renew the free domain before it expires, or everything stops.

## Troubleshooting

- **Cloudflare says domain not active**: nameservers at DNSHE are
  wrong or still spreading. Recheck Step 3 and wait.
- **Tunnel authorize fails**: Cloudflare email not verified.
  Verify, then run `cloudflared tunnel login` again.
- **Browser shows Cloudflare error 1033**: tunnel not running or
  config file wrong. Check the cloudflared log.
- **Client cannot connect but browser test works**: check path,
  SNI, WS Host, and port 443 in the client. Re-import the link.
- **Everything worked, then stopped after VPS restart**: log in by
  SSH once so the start scripts run, then test again.

## License

MIT
