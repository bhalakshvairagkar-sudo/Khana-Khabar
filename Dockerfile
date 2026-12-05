# Stage 1: Compile Flutter Web release bundle
FROM ghcr.io/cirruslabs/flutter:stable AS builder
WORKDIR /app

COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get

COPY . .
RUN flutter build web --release --no-wasm-dry-run --dart-define=GEMINI_PROXY_URL=/api/gemini

# Stage 2: Lightweight Node server serving build/web + /api/gemini proxy
FROM node:22-alpine
WORKDIR /app

COPY server.js ./
COPY --from=builder /app/build/web ./build/web

ENV PORT=10000
EXPOSE 10000

CMD ["node", "server.js"]
