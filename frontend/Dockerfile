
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

# Copy frontend application and static assets
COPY index.html /usr/share/nginx/html/index.html
COPY assets/ /usr/share/nginx/html/assets/

# The frontend footer displays the current copyright year.

# Run Nginx as the unprivileged user
USER 101
# Document the unprivileged Nginx port
EXPOSE 8080

# Start Nginx in the foreground
CMD ["nginx", "-g", "daemon off;"]
