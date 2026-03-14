#!/bin/bash

# OpenSense Traffic Shaper Installation Script
# This script downloads and installs the OpenSense traffic shaping tool

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# GitHub URL for the main script
SCRIPT_URL='https://raw.githubusercontent.com/moazizdev/opnsense-shape/main/opensense.sh'

# Installation directory
INSTALL_DIR="$HOME/.local/bin"

# Configuration directory
CONFIG_DIR="$HOME/.config"
CONFIG_FILE="$CONFIG_DIR/opensense.conf"

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if we're running as root (for system-wide install)
is_root() {
    [ "$EUID" -eq 0 ]
}

# Function to create keyboard shortcut
create_shortcut() {
    print_status "Creating keyboard shortcut Super+B for temporary disable..."

    # Create desktop entry for the shortcut
    local DESKTOP_DIR="$HOME/.local/share/applications"
    local SHORTCUT_FILE="$DESKTOP_DIR/opensense-temporary.desktop"

    mkdir -p "$DESKTOP_DIR"

    cat > "$SHORTCUT_FILE" << 'EOF'
[Desktop Entry]
Name=OpenSense Temporary Disable
Comment=Temporarily disable OpenSense traffic shaping
Exec=/home/mohamed/bin/opnsense.sh -t 1
Icon=preferences-system-network
Terminal=true
Type=Application
Categories=Network;
EOF

    # Set proper permissions
    chmod +x "$SHORTCUT_FILE"

    # Create or update the shortcut configuration
    local SHORTCUT_CONFIG="$HOME/.config/mint-shortcuts.conf"

    cat > "$SHORTCUT_CONFIG" << 'EOF'
[OpenSense]
Name=OpenSense Temporary Disable
Command=/home/mohamed/bin/opnsense.sh -t 1
Shortcut=Super+B
EOF

    print_warning "Keyboard shortcut created. You need to manually assign it:"
    print_warning "1. Open System Settings > Keyboard > Shortcuts"
    print_warning "2. Click 'Custom Shortcuts'"
    print_warning "3. Add a new shortcut with:"
    print_warning "   Name: OpenSense Temporary Disable"
    print_warning "   Command: /home/mohamed/bin/opnsense.sh -t 1"
    print_warning "4. Assign Super+B to it"
    print_warning ""
    print_warning "Alternatively, you can run:"
    print_warning "gsettings set org.cinnamon.desktop.keybindings.custom-keybinding:/org/cinnamon/desktop/keybindings/custom-keybindings/opensense-temporary/ name 'OpenSense Temporary Disable'"
    print_warning "gsettings set org.cinnamon.desktop.keybindings.custom-keybinding:/org/cinnamon/desktop/keybindings/custom-keybindings/opensense-temporary/ command '/home/mohamed/bin/opnsense.sh -t 1'"
    print_warning "gsettings set org.cinnamon.desktop.keybindings.custom-keybinding:/org/cinnamon/desktop/keybindings/custom-keybindings/opensense-temporary/ binding 'Super+B'"

    print_success "Shortcut configuration created. Please assign it manually in System Settings."
}

# Check dependencies
dependencies_check() {
    print_status "Checking dependencies..."

    local missing_deps=()

    # Check curl
    if ! command -v curl &> /dev/null; then
        missing_deps+=("curl")
    fi

    # Check jq
    if ! command -v jq &> /dev/null; then
        missing_deps+=("jq")
    fi

    # Check at (optional for scheduling)
    if ! command -v at &> /dev/null; then
        print_warning "'at' command not found. Scheduling features will be unavailable."
        print_warning "Install with: sudo apt install at"
    fi

    if [ ${#missing_deps[@]} -ne 0 ]; then
        print_error "Missing dependencies: ${missing_deps[*]}"
        print_error "Install with: sudo apt install ${missing_deps[*]}"
        exit 1
    fi

    print_success "All required dependencies are installed."

    # Check for notification support
    if command -v notify-send &> /dev/null; then
        print_success "Desktop notifications are available (notify-send found)."
        print_success "You'll get notifications when pipes are toggled or scheduled."
    else
        print_warning "Desktop notifications not available (notify-send not found)."
        print_warning "Notifications will be disabled. You can still use the tool without them."
    fi
}

# Download the main script
download_script() {
    print_status "Downloading OpenSense traffic shaper..."

    if ! curl -s -f -L "$SCRIPT_URL" -o "$INSTALL_DIR/opensense.sh"; then
        print_error "Failed to download the script from GitHub."
        print_error "Please check the URL and try again."
        exit 1
    fi

    print_success "Script downloaded successfully."
}

# Create configuration directory
create_config() {
    if [ ! -d "$CONFIG_DIR" ]; then
        print_status "Creating configuration directory..."
        mkdir -p "$CONFIG_DIR"
    fi

    if [ ! -f "$CONFIG_FILE" ]; then
        print_status "Creating example configuration file..."
        cat > "$CONFIG_FILE" << 'EOF'
# OpenSense Traffic Shaper Configuration
# Edit these values with your actual credentials and settings

# Your OpenSense API key
OPNS_KEY='your-api-key-here'

# Your OpenSense API secret
OPNS_SECRET='your-api-secret-here'

# IP address of your OpenSense firewall
IPFW='192.168.10.1'

# Base URL for OpenSense API
BASE_URL='https://192.168.10.1/api'

# Endpoint for getting pipe information
GET_PIPE_ENDPOINT='trafficshaper/settings/getPipe'

# Pipe UUIDs for your traffic shaping rules
# Replace these with your actual pipe UUIDs
PIPE_UUIDS=('uuid1' 'uuid2')
EOF
        print_warning "Example configuration created at $CONFIG_FILE"
        print_warning "Please edit this file with your actual credentials before using the tool."
    fi
}

# Make the script executable
make_executable() {
    print_status "Making script executable..."
    chmod +x "$INSTALL_DIR/opensense.sh"
    print_success "Script is now executable."
}

# Create symlink for easy access
create_symlink() {
    print_status "Creating symlink in $HOME/bin..."

    if [ ! -d "$HOME/bin" ]; then
        mkdir -p "$HOME/bin"
    fi

    if [ -L "$HOME/bin/opensense" ] || [ -f "$HOME/bin/opensense" ]; then
        rm "$HOME/bin/opensense"
    fi

    ln -sf "$INSTALL_DIR/opensense.sh" "$HOME/bin/opensense"
    print_success "Symlink created. You can now run 'opensense' from anywhere."
}

# Verify installation
verify_installation() {
    print_status "Verifying installation..."

    if [ -x "$INSTALL_DIR/opensense.sh" ]; then
        print_success "Installation verified successfully."
        print_success "You can now use the tool by running:"
        print_success "  opensense              # Toggle pipes and show status"
        print_success "  opensense --temp 30    # Disable for 30 minutes"
        print_success "  opensense --help       # Show help"
        print_success ""
        print_warning "IMPORTANT: Edit $CONFIG_FILE with your actual credentials before use."
    else
        print_error "Installation verification failed."
        exit 1
    fi
}

# Create keyboard shortcut
create_shortcut() {
    print_status "Creating keyboard shortcut Super+B for temporary disable..."

    # Determine the command to use
    # If symlink is created, use "opensense" otherwise use full path to script
    local EXEC_CMD
    if [ "${CREATE_SYMLINK:-true}" = true ] && [ -x "$HOME/bin/opensense" ]; then
        EXEC_CMD="opensense -t 1"
    else
        EXEC_CMD="$INSTALL_DIR/opensense.sh -t 1"
    fi

    # Create desktop entry for the shortcut
    local DESKTOP_DIR="$HOME/.local/share/applications"
    local SHORTCUT_FILE="$DESKTOP_DIR/opensense-temporary.desktop"

    mkdir -p "$DESKTOP_DIR"

    cat > "$SHORTCUT_FILE" << EOF
[Desktop Entry]
Name=OpenSense Temporary Disable
Comment=Temporarily disable OpenSense traffic shaping
Exec=$EXEC_CMD
Icon=preferences-system-network
Terminal=true
Type=Application
Categories=Network;
EOF

    # Set proper permissions
    chmod +x "$SHORTCUT_FILE"

    # Create shortcut configuration instructions
    local SHORTCUT_CONFIG="$HOME/.config/opensense-shortcut-instructions.txt"

    cat > "$SHORTCUT_CONFIG" << EOF
Keyboard Shortcut Setup for OpenSense Traffic Shaper
=====================================================

To create the Super+B keyboard shortcut:

1. Open System Settings > Keyboard > Shortcuts
2. Click 'Custom Shortcuts'
3. Click '+' to add a new shortcut
4. Fill in:
   - Name: OpenSense Temporary Disable
   - Command: $EXEC_CMD
   - Shortcut: Press Super+B
5. Click Add

Alternatively, if you're using Cinnamon desktop, run these commands:

gsettings set org.cinnamon.desktop.keybindings.custom-keybinding:/org/cinnamon/desktop/keybindings/custom-keybindings/opensense-temporary/ name 'OpenSense Temporary Disable'
gsettings set org.cinnamon.desktop.keybindings.custom-keybinding:/org/cinnamon/desktop/keybindings/custom-keybindings/opensense-temporary/ command '$EXEC_CMD'
gsettings set org.cinnamon.desktop.keybindings.custom-keybinding:/org/cinnamon/desktop/keybindings/custom-keybindings/opensense-temporary/ binding 'Super+B'

Note: After running the gsettings commands, you may need to restart Cinnamon or log out and back in.
EOF

    print_warning "Keyboard shortcut configuration guide created at: $SHORTCUT_CONFIG"
    print_warning "Please follow the instructions to set up Super+B shortcut in System Settings."
    print_warning ""
    print_warning "Note: Desktop notifications are automatic if notify-send is available."
    print_warning "You'll get a notification when pipes are disabled/enabled."
    print_warning ""
    print_warning "Quick Manual Setup Steps:"
    print_warning "1. Open System Settings > Keyboard > Shortcuts > Custom Shortcuts"
    print_warning "2. Add a new shortcut named 'OpenSense Temporary Disable'"
    print_warning "   with command: $EXEC_CMD"
    print_warning "3. Set the keyboard shortcut to Super+B"
}

# Main installation function
main() {
    print_status "OpenSense Traffic Shaper Installation"
    print_status "========================================"

    # Check if we're running as root
    if is_root; then
        print_warning "Running as root. Installing system-wide..."
        INSTALL_DIR="/usr/local/bin"
    fi

    # Check dependencies
    dependencies_check

    # Create installation directory if it doesn't exist
    if [ ! -d "$INSTALL_DIR" ]; then
        print_status "Creating installation directory..."
        mkdir -p "$INSTALL_DIR"
    fi

    # Download the script
    download_script

    # Create configuration
    create_config

    # Make executable
    make_executable

    # Create symlink if not disabled
    if [ "${CREATE_SYMLINK:-true}" = true ]; then
        create_symlink
    fi

    # Create keyboard shortcut if requested
    if [ "${CREATE_SHORTCUT:-false}" = true ]; then
        create_shortcut
    fi

    # Verify installation
    verify_installation

    print_status "Installation complete!"
}

# Handle command line arguments
case "${1:-}" in
    --help|-h)
        echo "OpenSense Traffic Shaper Installation Script"
        echo ""
        echo "Usage: $0 [OPTIONS]"
        echo ""
        echo "Options:"
        echo "  --help, -h      Show this help message"
        echo "  --no-symlink    Install without creating symlink"
        echo "  --system        Install system-wide (requires root)"
        echo "  --shortcut      Create keyboard shortcut (Super+B)"
        echo ""
        echo "Examples:"
        echo "  $0              # Install with default options"
        echo "  $0 --system     # Install system-wide (requires sudo)"
        echo "  $0 --no-symlink # Install without creating symlink"
        echo "  $0 --shortcut   # Install with keyboard shortcut"
        exit 0
        ;;
    --no-symlink)
        CREATE_SYMLINK=false
        ;;
    --system)
        if ! is_root; then
            print_error "--system option requires root privileges"
            exit 1
        fi
        INSTALL_DIR="/usr/local/bin"
        ;;
    --shortcut)
        CREATE_SHORTCUT=true
        ;;
    *)
        # Default behavior
        ;;
esac

# Run the main function
main "$@"