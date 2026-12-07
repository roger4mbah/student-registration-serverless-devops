
# Use the official unprivileged Nginx Alpine image
FROM nginxinc/nginx-unprivileged:alpine

# Temporarily become root to update operating-system packages
USER root

# Upgrade installed Alpine packages to available security fixes
RUN apk upgrade --no-cache

# Return to the non-root Nginx user

# Copy custom Nginx configuration
COPY nginx.conf /etc/nginx/conf.d/default.conf

ARG API_ENDPOINT

COPY config.js /usr/share/nginx/html/config.js

RUN sed -i "s|__API_ENDPOINT__|${API_ENDPOINT}|g" \
    /usr/share/nginx/html/config.js
USER 101
# Copy frontend application
COPY index.html /usr/share/nginx/html/index.html

# Document the unprivileged Nginx port
EXPOSE 8080

# Start Nginx in the foreground
CMD ["nginx", "-g", "daemon off;"]
