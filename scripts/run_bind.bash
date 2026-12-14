#!/usr/bin/env bash
#
# run_bind.sh - (re)starts BIND (named) without making changes to the configuration
#
# Usage: run_bind.sh [-d] [-b]
#   -d   debug mode: run named under gdb with -d 10 (always in the foreground)
#   -b   run named in the background (as a daemon) instead of the foreground
#   -h   show this help
#
# Foreground mode runs "named -g -d 3": named stays attached to this terminal and
# logs to stderr. Stop it with Ctrl+C. Background mode runs "named -d 3", which
# detaches and logs according to named.conf.

usage() {
    sed -n '3,13p' "$0" | sed 's/^# \{0,1\}//'
}

DEBUG=false
BACKGROUND=false
while getopts ":dbh" opt; do
    case $opt in
        d) DEBUG=true ;;
        b) BACKGROUND=true ;;
        h) usage; exit 0 ;;
        \?) echo "Error: unknown option -$OPTARG" >&2; usage >&2; exit 1 ;;
    esac
done
shift $((OPTIND - 1))
if [ "$#" -ne 0 ]; then
    echo "Error: unexpected argument '$1'" >&2
    usage >&2
    exit 1
fi
if [ "$DEBUG" = true ] && [ "$BACKGROUND" = true ]; then
    echo "Error: debug mode runs named under gdb and cannot be combined with -b" >&2
    exit 1
fi

# print information before running
version_file=/OQS-bind/VERSION
version=0
if [[ -f $version_file ]]; then
    version=$(<$version_file)
fi
echo "bind version: $version"
echo "named version: $(named -v)"

namedconf_file="/usr/local/etc/named.conf"
udp_mode=NONE
if [[ -f $namedconf_file ]]; then
    udp_mode=$(sed -n 's/.*udp-fragmentation\s\+\([^;]*\).*/\1/p' $namedconf_file)
fi
echo "udp fragmentation: $udp_mode"

if [ "$DEBUG" = true ]; then
    run_mode="debug (gdb, foreground, -d 10)"
elif [ "$BACKGROUND" = true ]; then
    run_mode="background (-d 3)"
else
    run_mode="foreground (-g -d 3)"
fi
echo "run mode: $run_mode"

dir=/usr/local/etc/bind/zones/
echo -e "---------------------------"
echo -e "|     Available Keys      |"
echo -e "---------------------------"
while read -r file; do
    FILE_ALG=$(sed -n '2p' "$file" | awk -F'[()]' '{print $2}')
    # check if key file exists
    key_file="${file%.private}.key"
    if [ ! -f "$key_file" ]; then
        echo "Error: Cannot find '$key_file'"
        exit 1
    fi
    # read keyfile
    first_line=$(sed -n '1p' "$key_file")
    if [[ "$first_line" == *"This is a key-signing key"* ]]; then
        echo "KSK Algorithm: $FILE_ALG"
    elif [[ "$first_line" == *"This is a zone-signing key"* ]]; then
        echo "ZSK Algorithm: $FILE_ALG"
    else
        echo "Error: '$key_file' is neither a KSK or ZSK"
        exit 1
    fi
done < <(find "$dir" -type f -name "K*.private")
echo -e "---------------------------"
read -p "do you want to run bind with these settings? (Y/N): " choice

if [[ ! "$choice" =~ ^[Yy]$ ]]; then
    echo "aborting..."
    exit 1
fi

# stop a running named and wait (up to 10 s) until it has really exited,
# so the new instance can bind to port 53
if pgrep -x named >/dev/null; then
    echo "stopping running named (PID $(pgrep -x named | tr '\n' ' '))..."
    pkill -x named
    for _ in $(seq 100); do
        pgrep -x named >/dev/null || break
        sleep 0.1
    done
    if pgrep -x named >/dev/null; then
        echo "Error: named is still running after 10 s" >&2
        exit 1
    fi
fi

if [ "$DEBUG" = true ]; then
    echo "DEBUG MODE"
    gdb --batch -ex "run" -ex "bt" -ex "quit" --args named -g -d 10
elif [ "$BACKGROUND" = true ]; then
    if ! named -d 3; then
        echo "Error: named failed to start" >&2
        exit 1
    fi
    sleep 1
    pid=$(pgrep -o -x named)
    if [ -z "$pid" ]; then
        echo "Error: named exited right after starting (check its log)" >&2
        exit 1
    fi
    echo "named running in the background, PID $pid"
else
    # exec replaces this script with named, so named keeps this script's PID
    echo "named running in the foreground, PID $$ (Ctrl+C to stop)"
    exec named -g -d 3
fi