FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y unzip curl

# Pre-download the ZIP file from awscli.amazonaws.com, eg 
#    curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"

COPY awscliv2.zip .

RUN unzip awscliv2.zip && ./aws/install \
 && rm -rf awscliv2.zip aws /var/lib/apt/lists/*

