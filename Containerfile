FROM alpine:latest

RUN apk upgrade --no-cache && \
 apk add --no-cache bash bind-tools && \
 rm -rf /var/lib/apt/lists/* 

RUN apk add --no-cache aws-cli

COPY update_dns.sh ./
