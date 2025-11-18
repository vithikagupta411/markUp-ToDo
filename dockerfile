# Use the official Flutter image
FROM ghcr.io/cirruslabs/flutter:stable

# Set working directory
WORKDIR /app

# Copy everything
COPY . .

# Enable web
RUN flutter config --enable-web

# Get dependencies
RUN flutter pub get

# Build the Flutter web release
RUN flutter build web --release

# Use a lightweight NGINX server to host the web build
FROM nginx:alpine

# Copy build output to Nginx web directory
COPY --from=0 /app/build/web /usr/share/nginx/html

# Expose port 80
EXPOSE 80

# Start Nginx
CMD ["nginx", "-g", "daemon off;"]
