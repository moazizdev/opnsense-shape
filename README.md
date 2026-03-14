# OpenSense Traffic Shaper

A simple network traffic shaping utility for OpenSense firewall that toggles bandwidth limiting pipes on/off.

**Repository:** https://github.com/moazizdev/opnsense-shape

## Quick Install (One Command)

Install directly from GitHub without cloning:

```bash
curl -fsSL https://raw.githubusercontent.com/moazizdev/opnsense-shape/main/install.sh | bash
```

This single command will:
- Download the latest version automatically
- Install to `~/.local/bin/opensense.sh`
- Create an `opensense` command in your PATH
- Generate a configuration file at `~/.config/opensense.conf`

**Important:** After installation, edit `~/.config/opensense.conf` with your actual API credentials before use.

---

## Installation

### Method 1: Quick Install (One Command)

```bash
curl -fsSL https://raw.githubusercontent.com/moazizdev/opnsense-shape/main/install.sh | bash
```

This will:
- Download the latest version from GitHub
- Install the script to `~/.local/bin/opensense.sh`
- Create an `opensense` command accessible from anywhere
- Generate a configuration file at `~/.config/opensense.conf`

**Note:** You must edit the configuration file with your actual credentials before use.

### Method 3: Install with Desktop Notifications and Keyboard Shortcut

For a complete installation with both notifications and keyboard shortcut:

```bash
./install.sh --shortcut
```

Or during quick install:

```bash
curl -fsSL https://raw.githubusercontent.com/moazizdev/opnsense-shape/main/install.sh | bash -- --shortcut
```

**Note:** The shortcut installation requires manual final steps in System Settings.

---

### Method 2: Manual Download


   ```bash
   curl -fsSL https://raw.githubusercontent.com/moazizdev/opnsense-shape/main/opensense.sh -o ~/.local/bin/opensense.sh
   chmod +x ~/.local/bin/opensense.sh
   ```

3. **Create a configuration file:**

   ```bash
   mkdir -p ~/.config
   cat > ~/.config/opensense.conf << 'EOF'
   OPNS_KEY='your-api-key'
   OPNS_SECRET='your-api-secret'
   IPFW='192.168.10.1'
   BASE_URL='https://192.168.10.1/api'
   GET_PIPE_ENDPOINT='trafficshaper/settings/getPipe'
   PIPE_UUIDS=('your-pipe-uuid-1' 'your-pipe-uuid-2')
   EOF
   ```

4. **Add to PATH (if needed):**

   ```bash
   echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
   source ~/.bashrc
   ```

## Usage

### Basic Commands

- `./opensense.sh` - Toggle bandwidth limiting pipes (on/off) and show current status
- `./opensense.sh status` - Show current pipe status

### Advanced Commands

- `./opensense.sh --temp <minutes>` - Disable pipes temporarily for specified minutes
- `./opensense.sh --cancel` - Cancel any scheduled re-enable jobs
- `./opensense.sh --help` - Show detailed help message

### Desktop Notifications

The script automatically shows desktop notifications when:
- Pipes are toggled (enabled/disabled)
- Scheduling temporary disable with `--temp`

**Requirements:**
- Works automatically if `notify-send` is available (most Linux systems)
- No extra installation needed on Linux Mint, Ubuntu, Fedora, etc.
- Notifications appear even if you run the script from terminal

### Keyboard Shortcut

You can create a keyboard shortcut (Super+B) for quick temporary disable:

```bash
./install.sh --shortcut
```

This will:
- Create a configuration file for the shortcut
- Prepare the shortcut setup
- Guide you through manual assignment in System Settings

**Manual Assignment Steps:**
1. Open System Settings > Keyboard > Shortcuts
2. Click 'Custom Shortcuts'
3. Add a new shortcut with:
   - Name: OpenSense Temporary Disable
   - Command: `/home/mohamed/bin/opnsense.sh -t 1`
4. Assign Super+B to it

**Alternative (for Cinnamon desktop):**
```bash
gsettings set org.cinnamon.desktop.keybindings.custom-keybinding:/org/cinnamon/desktop/keybindings/custom-keybindings/opensense-temporary/ name 'OpenSense Temporary Disable'
gsettings set org.cinnamon.desktop.keybindings.custom-keybinding:/org/cinnamon/desktop/keybindings/custom-keybindings/opensense-temporary/ command '/home/mohamed/bin/opnsense.sh -t 1'
gsettings set org.cinnamon.desktop.keybindings.custom-keybinding:/org/cinnamon/desktop/keybindings/custom-keybindings/opensense-temporary/ binding 'Super+B'
```

## Examples

```bash
# Toggle pipes and check status
./opensense.sh

# Disable pipes for 30 minutes, then auto-reenable
./opensense.sh --temp 30

# Cancel scheduled auto-reenable
./opensense.sh --cancel
```

## Configuration

The script supports configuration via a file at `~/.config/opensense.conf`. If this file doesn't exist, the script will use default settings and prompt you to create one.

### Required Configuration

- **OPNS_KEY**: Your OpenSense API key
- **OPNS_SECRET**: Your OpenSense API secret
- **IPFW**: IP address of your OpenSense firewall
- **BASE_URL**: Base API URL
- **GET_PIPE_ENDPOINT**: Endpoint for getting pipe information
- **PIPE_UUIDS**: Array of pipe UUIDs to manage

## Security Considerations

- **API Credentials**: Store credentials in the config file rather than hardcoding them in the script
- **Network Access**: Script communicates over HTTPS with your firewall
- **File Permissions**: Ensure the config file is only readable by your user

## Dependencies

The OpenSense traffic shaper requires:

- **Required:**
  - `curl` - For API communication
  - `jq` - For JSON parsing

- **Optional:**
  - `at` - For scheduling automatic re-enable (used with `--temp` option)
  - `libnotify-bin` (or equivalent) - For desktop notifications (most distros have this pre-installed)

**Note:** Desktop notifications are automatically used if `notify-send` is available. No extra installation needed on most systems! Works out-of-the-box on Linux Mint, Ubuntu, Fedora, and many others.

Install dependencies on Debian/Ubuntu:

```bash
sudo apt update
sudo apt install curl jq at
```

For `at` scheduling, also enable and start the service:

```bash
sudo systemctl start atd
sudo systemctl enable atd
```

## System-Wide Installation

To install system-wide (available to all users, requires root):

```bash
curl -fsSL https://raw.githubusercontent.com/moazizdev/opnsense-shape/main/install.sh | sudo bash
```

Or use the `--system` flag:

```bash
./install.sh --system
```

## Troubleshooting

- **Permission denied**: Run `chmod +x opensense.sh`
- **'at' command not found**: Install with `sudo apt install at`
- **API errors**: Verify credentials and firewall IP in config file
- **Pipe not found**: Ensure UUIDs are correct for your specific firewall setup

### Notifications not showing

If you're not getting desktop notifications:

1. **Check if notify-send is installed:**
   ```bash
   which notify-send
   ```
   If not found, install `libnotify-bin`:
   ```bash
   sudo apt install libnotify-bin   # Debian/Ubuntu
   sudo dnf install libnotify       # Fedora
   sudo pacman -S libnotify         # Arch
   ```

2. **If notifications are suppressed:** Some systems disable notifications by default in battery/power saving mode. Check your power settings.

3. **If notifications don't appear when running from terminal:** The script automatically suppresses terminal output for API calls (using `> /dev/null`), but notifications should still work. If they don't, ensure your desktop environment's notification daemon is running.

4. **Test notifications manually:**
   ```bash
   notify-send "Test" "This is a test notification"
   ```
   If you see a notification bubble, the script's notifications should work too.

5. **Check for Desktop Environment conflicts:** Some minimal window managers don't include notification daemons. You may need to install `dunst` or another notification daemon.

## License

This project is provided as-is for personal use. Please ensure you have proper authorization to modify firewall settings on your network.

## Uninstall

To remove the tool:

```bash
# Remove the main script
rm ~/.local/bin/opensense.sh

# Remove symlink if it exists
rm ~/bin/opensense

# Remove configuration file (optional)
rm ~/.config/opensense.conf

# Remove installation directory (optional)
rmdir ~/.local/bin  # Only if empty
rmdir ~/.config     # Only if empty
```

Or, if installed system-wide:

```bash
sudo rm /usr/local/bin/opensense.sh
```

## Contributing

Feel free to submit issues or pull requests for improvements, bug fixes, or additional features.