# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview
This is a network traffic shaping utility for OpenSense firewall. The script `opensense.sh` toggles bandwidth limiting pipes on a local OpenSense firewall at IP 192.168.10.1.

## Commands
- `./opensense.sh` - Toggle bandwidth limiting pipes (on/off)
- `./opensense.sh status` - Show current pipe status

## Architecture
- Single bash script with embedded credentials
- Uses curl to communicate with OpenSense REST API
- Hardcoded pipe UUIDs for specific bandwidth limiting configurations
- Authentication via API key/secret pair
- Network operations target local firewall at 192.168.10.1

## Development Notes
- Script is self-contained with no external dependencies beyond curl and jq
- API credentials are embedded in the script (consider security implications)
- Pipe UUIDs are hardcoded for specific traffic shaping rules
- Reconfigures firewall service after pipe state changes
- Status reporting shows pipe description and activation state with emojis