FROM mhart/alpine-node:16 as builder
WORKDIR /usr/src/app
COPY package.json package-lock.json ./
RUN npm install
COPY . .
RUN npm run build

# nginx без root (uid 101, порт 8080) — требование PodSecurity "restricted" в namespace
FROM nginxinc/nginx-unprivileged:stable
COPY --from=builder /usr/src/app/dist/frontend/* /usr/share/nginx/html/
EXPOSE 8080