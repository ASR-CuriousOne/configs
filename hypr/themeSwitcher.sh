#!/bin/bash

# Check if a process is running
is_running() {
    pgrep -x "$1" >/dev/null 2>&1
}

# Stop Hyprpaper
stop_hyprpaper() {
    if is_running "hyprpaper"; then
        echo "Stopping Hyprpaper..."
        pkill -x hyprpaper
    fi
}

# Stop awww
stop_awww() {
    if is_running "awww-daemon"; then
        echo "Stopping awww..."
        awww kill
    fi
}

# Start Hyprpaper
start_hyprpaper() {
    echo "Starting Hyprpaper..."
    hyprpaper &
}

# Start awww
start_awww() {
    echo "Starting awww..."
    awww-daemon &
    # Example wallpaper (change path to your image)
    awww img "$HOME/Pictures/Wallpaper/MoonAndVenus.jpg" --transition-type fade
}

# Main logic
if is_running "hyprpaper"; then
	stop_awww
    start_awww
elif is_running "awww-daemon"; then
    stop_awww
    start_awww
else
    # If neither is running, default to Hyprpaper
    echo "Neither Hyprpaper nor awww is running. Starting Hyprpaper..."
    start_awww
fi

