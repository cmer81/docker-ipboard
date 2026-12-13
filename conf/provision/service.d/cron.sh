#!/usr/bin/env bash

IMAGE_FAMILY=$(docker-image-info family)

case "$IMAGE_FAMILY" in
    Debian|Ubuntu)
        apt-install cron
        ;;

    RedHat)
        yum-install cronie
        ;;

    Alpine)
        # BusyBox crond only reads /var/spool/cron/crontabs and ignores /etc/cron.d,
        # where /opt/docker/etc/cron files and docker-cronjob entries are installed.
        # cronie replaces /usr/sbin/crond and supports /etc/cron.d (with a user column).
        apk-install cronie
        ;;
esac
