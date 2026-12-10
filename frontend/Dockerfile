
# Use the official unprivileged Nginx Alpine image
FROM nginxinc/nginx-unprivileged:alpine

# Temporarily become root to update operating-system packages
USER root

# Upgrade installed Alpine packages to available security fixes
RUN apk upgrade --no-cache

# Return to the non-root Nginx user

# Copy custom Nginx configuration
COPY nginx.conf /etc/nginx/conf.d/default.conf



COPY config.js /usr/share/nginx/html/config.js
USER 101
# Copy frontend application
# Copy frontend application
COPY index.html /usr/share/nginx/html/index.html

# Copy static frontend assets
COPY assets/ /usr/share/nginx/html/assets/
# Document the unprivileged Nginx port
EXPOSE 8080

# Start Nginx in the foreground
CMD ["nginx", "-g", "daemon off;"]
