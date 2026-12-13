# Install crontab files

if [[ -d "/opt/docker/etc/cron" ]]; then
    mkdir -p /etc/cron.d/

    find /opt/docker/etc/cron -type f ! -name '.*' | while read CRONTAB_FILE; do
        CRONTAB_TARGET="/etc/cron.d/$(basename "$CRONTAB_FILE")"

        # cron ignores files that are not owned by root or that are writable by
        # group/others, so install a copy instead of changing the source file
        # (which may be a read-only mount owned by the host user)
        install -m 0644 -o root -g root -- "$CRONTAB_FILE" "$CRONTAB_TARGET"

        # add newline, cron needs this
        echo >> "$CRONTAB_TARGET"
    done
fi
