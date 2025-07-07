#!/bin/bash

# (optional) You might need to set your PATH variable at the top here
# depending on how you run this script
#PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

# Hosted Zone ID e.g. BJBK35SKMM9OE
ZONEID="$1"
[ -z "$ZONEID" ] && echo "Error: ZoneID required." && exit 1

# The CNAME you want to update e.g. hello.example.com
FQDN="$2"
[ -z "$FQDN" ] && echo "Error: FQDN required." && exit 1

# DNS domain (zone) where authorotative address is located.  Used to Bypass DNS ttl.  Default 
# same as fqdn minus leading part up to first .)
AUTH_DOMAIN="$3"

[ -z "$AUTH_DOMAIN" ] && AUTH_DOMAIN=${FQDN#*\.}
nameserver=$(dig +short NS $AUTH_DOMAIN | shuf -n1)
[ -z "$nameserver" ] && echo "Error: Unable to find Authorotative NS for Zone '$AUTH_ZONE'" && exit 1

set -o nounset

# More advanced options below
# The Time-To-Live of this recordset
TTL=600
# Change this if you want
COMMENT="Auto updating @ `date`"
# Change to AAAA if using an IPv6 address
TYPE="A"

# Get the external IP address from OpenDNS (more reliable than other providers)
detected_ip=`dig -4 +short myip.opendns.com @resolver1.opendns.com`
#detected_ip=`curl -4 icanhazip.com`

function valid_ip()
{
    local  ip=$1
    local  stat=1

    if [[ $ip =~ ^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}$ ]]; then
        OIFS=$IFS
        IFS='.'
        ip=($ip)
        IFS=$OIFS
        [[ ${ip[0]} -le 255 && ${ip[1]} -le 255 \
            && ${ip[2]} -le 255 && ${ip[3]} -le 255 ]]
        stat=$?
    fi
    return $stat
}

# Get current dir
# (from http://stackoverflow.com/a/246128/920350)
DIR="$HOME/log/ip_update/"
mkdir -p "$DIR"
LOGFILE="$DIR/update-route53.log"
IPFILE="$DIR/last_address.$FQDN.ip"

if ! valid_ip $detected_ip; then
    echo "Invalid IP address: $detected_ip" >> "$LOGFILE"
    exit 1
fi

# Check if the IP has changed
if [ ! -f "$IPFILE" ]
    then
    touch "$IPFILE"
fi

get_current_address() {
    #cat $IPFILE
    dig +short $1 @$nameserver
}

dns_address=$(get_current_address $FQDN)

echo FQDN: $FQDN
echo Name Server: $nameserver
echo Resolved Address: $dns_address
echo Detected Address: $detected_ip

if [ "$dns_address" = "$detected_ip" ]; then
    # code if found
    echo "IP is still $detected_ip. Exiting" >> "$LOGFILE"
    exit 0
else
    echo "IP has changed to $detected_ip" >> "$LOGFILE"
    # Fill a temp file with valid JSON
    TMPFILE=$(mktemp /tmp/temporary-file.XXXXXXXX)
    cat > ${TMPFILE} << EOF
    {
      "Comment":"$COMMENT",
      "Changes":[
        {
          "Action":"UPSERT",
          "ResourceRecordSet":{
            "ResourceRecords":[
              {
                "Value":"$detected_ip"
              }
            ],
            "Name":"$FQDN",
            "Type":"$TYPE",
            "TTL":$TTL
          }
        }
      ]
    }
EOF

    # Update the Hosted Zone record
    aws route53 change-resource-record-sets \
        --hosted-zone-id $ZONEID \
        --change-batch file://"$TMPFILE" >> "$LOGFILE" \
        --profile default
    rc=$?
    [ "$rc" -eq 0 ] && \
         echo "$detected_ip" > "$IPFILE" && \
         echo "Updated Address for $FQDN to $detected_ip - RC=$?" >> "$LOGFILE"

    # Clean up
    rm $TMPFILE
fi

# All Done - cache the IP address for next time
