#!/usr/bin/env bash

if [[ -z "$CONTAINER_UID" ]]; then
    export CONTAINER_UID="application"
fi

set -o pipefail  # trace ERR through pipes
set -o errtrace  # trace ERR through 'time command' and other functions
set -o nounset   ## set -u : exit the script if you try to use an uninitialised variable
set -o errexit   ## set -e : exit the script if any statement returns a non-true return value

# The container must start as root: provisioning needs it, and services drop their
# privileges themselves (nginx workers run as nginx, PHP-FPM pools as $APPLICATION_USER).
# gosu is no longer setuid, so a container started as another user cannot silently
# escalate back to root.
if [[ "$UID" -ne 0 ]]; then
    echo "ERROR: this image must be started as root (current UID: $UID)." >&2
    echo "       Do not set --user / runAsUser: services already run as unprivileged users." >&2
    exit 1
fi

trap 'echo sigterm ; exit' SIGTERM
trap 'echo sigkill ; exit' SIGKILL

# sanitize input and set task
TASK="$(echo $1| sed 's/[^-_a-zA-Z0-9]*//g')"

source /opt/docker/bin/config.sh

createDockerStdoutStderr

if [[ "$UID" -eq 0 ]]; then
    # Only run provision if user is root

    if [ "$TASK" == "supervisord" -o "$TASK" == "noop" ]; then
        # Visible provisioning
        runProvisionEntrypoint
    else
        # Hidden provisioning
        runProvisionEntrypoint  > /dev/null
    fi
fi

#############################
## COMMAND
#############################

runEntrypoints "$@"
