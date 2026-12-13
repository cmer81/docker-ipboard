#!/usr/bin/env bash

# Init vars
if [[ -z "$SERVICE_CRON_OPTS" ]]; then SERVICE_CRON_OPTS=""; fi

source /opt/docker/bin/config.sh

includeScriptDir "/opt/docker/bin/service.d/cron.d/"

# -m off: no MTA in the image, do not try to mail job output
exec /usr/sbin/crond -f -m off $SERVICE_CRON_OPTS
