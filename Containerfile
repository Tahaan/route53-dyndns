FROM alpine:latest

RUN apk upgrade --no-cache && \
 apk add --no-cache bash bind-tools && \
 rm -rf /var/lib/apt/lists/* 

RUN apk add --no-cache aws-cli

ENV AWS_ACCESS_KEY_ID=""
ENV AWS_SECRET_ACCESS_KEY=""
ENV ZONEID=""
ENV FQDN=""
ENV AUTH_DOMAIN=""

COPY update_dns.sh ./
