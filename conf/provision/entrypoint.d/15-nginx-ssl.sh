# Default TLS certificate for the HTTPS vhost (port 443).
#
# No key is shipped in the image: on first start, each container generates its own
# self-signed certificate. To use a real certificate, mount server.crt and server.key
# into /opt/docker/etc/nginx/ssl/ (or terminate TLS in a reverse proxy).

NGINX_SSL_DIR="/opt/docker/etc/nginx/ssl"

if [[ ! -f "${NGINX_SSL_DIR}/server.key" && ! -f "${NGINX_SSL_DIR}/server.crt" ]]; then
    # First domain of WEB_ALIAS_DOMAIN (space separated, like nginx server_name)
    NGINX_SSL_CN="${WEB_ALIAS_DOMAIN%% *}"
    NGINX_SSL_CN="${NGINX_SSL_CN:-localhost}"

    echo "Generating self-signed TLS certificate for ${NGINX_SSL_CN}"
    mkdir -p "${NGINX_SSL_DIR}"
    (
        umask 077
        openssl req -x509 -newkey rsa:2048 -nodes -sha256 -days 3650 \
            -subj "/CN=${NGINX_SSL_CN}" \
            -addext "subjectAltName=DNS:${NGINX_SSL_CN}" \
            -keyout "${NGINX_SSL_DIR}/server.key" \
            -out "${NGINX_SSL_DIR}/server.crt" 2>/dev/null
    ) || echo "WARNING: could not generate the TLS certificate, nginx will fail to start on port 443"
    unset NGINX_SSL_CN
elif [[ ! -f "${NGINX_SSL_DIR}/server.key" || ! -f "${NGINX_SSL_DIR}/server.crt" ]]; then
    echo "WARNING: ${NGINX_SSL_DIR} must contain both server.crt and server.key"
fi

unset NGINX_SSL_DIR
