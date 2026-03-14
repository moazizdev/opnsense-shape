#!/bin/bash
CONFIG_FILE="$HOME/.config/opensense.conf"

# Check for notification support (optional - works if notify-send is available)
if command -v notify-send &> /dev/null; then
    NOTIFY_AVAILABLE=true
else
    NOTIFY_AVAILABLE=false
fi

# Load config if exists
if [ -f "$CONFIG_FILE" ]; then
    source "$CONFIG_FILE"
else
    # Default values if config doesn't exist
    echo "No config file found. Using default settings."
    echo "Create ~/.config/opensense.conf with your credentials for better security."
    echo ""
    echo "Example config file content:"
    echo "OPNS_KEY='your-api-key-here'"
    echo "OPNS_SECRET='your-api-secret-here'"
    echo "IPFW='192.168.10.1'"
    echo "BASE_URL='https://192.168.10.1/api'"
    echo "GET_PIPE_ENDPOINT='trafficshaper/settings/getPipe'"
    echo ""
    echo "Example pipe UUIDs (replace with your actual pipe IDs):"
    echo "PIPE_UUIDS=('uuid1' 'uuid2')"
    echo ""
    echo "To install 'at' for scheduling:"
    echo "sudo apt install at"
    echo "sudo systemctl start atd"
    echo "sudo systemctl enable atd"
fi

# Function to send desktop notification
send_notification() {
    local title="$1"
    local message="$2"
    local urgency="${3:-normal}"  # low, normal, critical

    if [ "$NOTIFY_AVAILABLE" = true ]; then
        notify-send -u "$urgency" "$title" "$message" &
        disown 2>/dev/null || true
    fi
}

# Function to toggle all pipes
toggle_pipe() {
    for uuid in "${PIPE_UUIDS[@]}"; do
        curl -s -k -u "$OPNS_KEY:$OPNS_SECRET" \
        "https://$IPFW/api/trafficshaper/settings/togglePipe/$uuid" \
        -d '{}' > /dev/null
    done

    curl -s -k -u "$OPNS_KEY:$OPNS_SECRET" \
    "https://$IPFW/api/trafficshaper/service/reconfigure" \
    -d '{}' > /dev/null
}

# Function to check pipe status and get current state
check_pipes_state() {
    local all_enabled=true
    local all_disabled=true

    for uuid in "${PIPE_UUIDS[@]}"; do
        response=$(curl -s -k -u "$OPNS_KEY:$OPNS_SECRET" \
        "${BASE_URL}/${GET_PIPE_ENDPOINT}/${uuid}")
        is_active=$(echo "$response" | jq -r '.pipe.enabled')
        description=$(echo "$response" | jq -r '.pipe.description')

        if [ "$is_active" != "1" ]; then
            all_enabled=false
        fi
        if [ "$is_active" = "1" ]; then
            all_disabled=false
        fi
    done

    if [ "$all_enabled" = true ]; then
        echo "enabled"
    elif [ "$all_disabled" = true ]; then
        echo "disabled"
    else
        echo "mixed"
    fi
}

# Function to disable all pipes
disable_pipe() {
    # First check current status of each pipe
    local all_enabled=true
    for uuid in "${PIPE_UUIDS[@]}"; do
        response=$(curl -s -k -u "$OPNS_KEY:$OPNS_SECRET" \
        "${BASE_URL}/${GET_PIPE_ENDPOINT}/${uuid}")
        is_active=$(echo "$response" | jq -r '.pipe.enabled')
        if [ "$is_active" != "1" ]; then
            all_enabled=false
            break
        fi
    done

    # Only disable if at least one is enabled (or if we want to force disable)
    if [ "$all_enabled" = true ] || [ "$1" = "force" ]; then
        toggle_pipe

        # Send notification if available
        if [ "$NOTIFY_AVAILABLE" = true ]; then
            send_notification "OpenSense Traffic Shaping" "Pipes have been disabled. Full bandwidth is now available." "normal"
        fi
    fi
}

# Function to enable all pipes
enable_pipe() {
    # Check if pipes are already enabled
    local all_disabled=true
    for uuid in "${PIPE_UUIDS[@]}"; do
        response=$(curl -s -k -u "$OPNS_KEY:$OPNS_SECRET" \
        "${BASE_URL}/${GET_PIPE_ENDPOINT}/${uuid}")
        is_active=$(echo "$response" | jq -r '.pipe.enabled')
        if [ "$is_active" = "1" ]; then
            all_disabled=false
            break
        fi
    done

    # Only enable if at least one is disabled (or if we want to force enable)
    if [ "$all_disabled" = true ] || [ "$1" = "force" ]; then
        toggle_pipe

        # Send notification if available
        if [ "$NOTIFY_AVAILABLE" = true ]; then
            send_notification "OpenSense Traffic Shaping" "Pipes have been enabled. Traffic shaping is active." "normal"
        fi
    fi
}

# Function to get pipe status
get_pipe_status() {
    local uuid=$1
    response=$(curl -s -k -u "$OPNS_KEY:$OPNS_SECRET" \
    "${BASE_URL}/${GET_PIPE_ENDPOINT}/${uuid}")

    is_active=$(echo "$response" | jq -r '.pipe.enabled')
    description=$(echo "$response" | jq -r '.pipe.description')

    if [ "$is_active" == "1" ]; then
        echo "Pipe with description $description is 🟢️ active."
    else
        echo "Pipe with description $description is 🔴️ inactive. Full speed is on ✅️"
    fi
}

# Function to run get pipe status for all pipes
run_get_pipe_status() {
    for uuid in "${PIPE_UUIDS[@]}"; do
        get_pipe_status "$uuid"
    done
}

# Function to schedule re-enable
schedule_reenable() {
    local minutes=$1
    local at_time="now + ${minutes} minutes"

    # Check if at is installed
    if ! command -v at > /dev/null 2>&1; then
        echo "Error: 'at' command not found."
        echo "Install with: sudo apt install at"
        echo "Then start the service: sudo systemctl start atd"
        echo ""
        echo "Pipes will NOT be re-enabled automatically."
        echo "Please remember to re-enable manually after ${minutes} minutes."
        return 1
    fi

    # Create the at job
    echo "$0 --reenable" | at "$at_time" 2>/dev/null

    if [ $? -eq 0 ]; then
        echo "Pipes will be automatically re-enabled in ${minutes} minute(s)."
        # Try to show scheduled time (at -c provides better info)
        local job_time=$(at -c 2>/dev/null | tail -1 | head -1 | cut -d' ' -f2- | xargs 2>/dev/null)
        if [ -n "$job_time" ]; then
            echo "Scheduled for: $job_time"
        fi
        echo "Use '$0 --cancel' to cancel the scheduled re-enable."

        # Send notification if available
        if [ "$NOTIFY_AVAILABLE" = true ]; then
            send_notification "OpenSense Traffic Shaping" "Pipes will be automatically re-enabled in ${minutes} minute(s)." "normal"
        fi
    else
        echo "Failed to schedule re-enable. Make sure 'at' daemon is installed and running."
        echo ""
        echo "Pipes will NOT be re-enabled automatically."
        echo "Please remember to re-enable manually after ${minutes} minutes."
    fi
}

# Function to cancel scheduled re-enable
cancel_scheduled() {
    local job_ids=$(atq | awk '{print $1}' 2>/dev/null)
    if [ -z "$job_ids" ]; then
        echo "No scheduled jobs found."
        return
    fi

    for job_id in $job_ids; do
        # Check if this job is our re-enable job
        job_cmd=$(at -c "$job_id" 2>/dev/null | grep -E "^\$0 --reenable$" || echo "")
        if [ -n "$job_cmd" ]; then
            atrm "$job_id" 2>/dev/null
            echo "Cancelled scheduled re-enable job #$job_id"
        fi
    done
}

# Function to show usage
show_usage() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  (no args)     Toggle pipe status and show current state"
    echo "  -t, --temp <minutes>  Disable pipes temporarily for specified minutes"
    echo "  --reenable    Internal command: re-enable pipes (used by at scheduler)"
    echo "  --cancel      Cancel any scheduled re-enable jobs"
    echo "  -h, --help    Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0              # Toggle pipes and show status"
    echo "  $0 --temp 30    # Disable pipes for 30 minutes, then auto-reenable"
    echo "  $0 --cancel     # Cancel scheduled auto-reenable"
    echo ""
    echo "Important Notes:"
    echo "- Make sure 'at' command is installed: sudo apt install at"
    echo "- Start atd service: sudo systemctl start atd"
    echo "- Enable atd on boot: sudo systemctl enable atd"
    echo "- Create config file for better security: ~/.config/opensense.conf"
}

# Main script logic
case "$1" in
    -t|--temp)
        if [ -z "$2" ]; then
            echo "Error: Please specify number of minutes"
            show_usage
            exit 1
        fi

        if ! [[ "$2" =~ ^[0-9]+$ ]]; then
            echo "Error: Minutes must be a positive number"
            exit 1
        fi

        MINUTES=$2
        echo "Disabling pipes for ${MINUTES} minute(s)..."
        disable_pipe force
        run_get_pipe_status
        schedule_reenable "$MINUTES"
        ;;

    --reenable)
        # Internal command called by at scheduler
        echo "Auto-reenabling pipes..."
        enable_pipe force
        run_get_pipe_status
        ;;

    --cancel)
        cancel_scheduled
        ;;

    -h|--help)
        show_usage
        ;;

    *)  # Default behavior - toggle and show status
        # Check current state first
        local current_state=$(check_pipes_state)

        toggle_pipe > /dev/null

        # Get new state
        local new_state=$(check_pipes_state)

        run_get_pipe_status

        # Send notification if state changed
        if [ "$NOTIFY_AVAILABLE" = true ] && [ "$current_state" != "$new_state" ]; then
            if [ "$new_state" = "enabled" ]; then
                send_notification "OpenSense Traffic Shaping" "Pipes are now enabled. Traffic shaping is active." "normal"
            elif [ "$new_state" = "disabled" ]; then
                send_notification "OpenSense Traffic Shaping" "Pipes are now disabled. Full bandwidth is available." "normal"
            fi
        fi
        ;;
esac