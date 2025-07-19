# route53-dyndns

Use Route53 as a DynDNS service, on your own domain, and avoid dyn-dns service charges.

The script will test the break-out IP and compare this with the resolved address for the name.  If it is different, it will update the record on Route53.

## Running directly:
To update DNS with the detected break-out IP, Create the below 6 line wrapper script to supply the details to the update script.


```bash
AWS_ACCESS_KEY_ID="TOKEN-ID-GOES-HERE"         # AWS CLI needs this to authenticate
AWS_SECRET_ACCESS_KEY="SECRET-TOKEN"           # AWS CLI needs this to authenticate
zoneid="AWS-ZONEID-GOES-HERE"                  # The Zone (resource) ID from AWS to update
fqdn="host.my-domain.com"                      # The DNS record to update.
dnszone="my-domain.com"                        # Authorotative DNS Domain. (Optional) Usually the same as the fqdn without 
                                               #  the host part (or parts)
bash update_dns.sh "$zoneid" "$fqdn" $dnszone
```

### Note: Optional DNS Zone
If the optional DNS Zone is omitted, the script will assume it is the same as the fqdn, minus the part up to the first `.`

### Note: Secret Token.
The secret token should be guarded as it can make changes to the specified DNS zone.  Make sure the script is properly secured 
on a host with good access control.

### Suggestion:  Use Route-53 Aliases to update multiple records at once.

Most home-users will have a single break-out IP, but you may want to update multiple names.  You can achieve this with a single A-record, and using CNames or Aliases for other records to point to this name.  Eg:

1. Create a basic A-record, eg gateway1.my-domain.com
2. Other records are ALIAS records, eg game-server.my-domain.com -> gateway1.my-domain.com
3. When updating, update only the gateway address.
4. Use the regular names as normal, eg tell your friends to connect to your own hosted game server at
 game-server.my-domain.com.  

Note that Aliases are an AWS/Route53 concept.  These will resolve directly to the address pointed at by the aliased record, without the extra Cname lookup as per the usual CNAME record type.


## Running in an OCI container

A sample OCI container (Podman/Docker) Container file is provided.  It can be used as contained environment to run the script, eg 
on Kubernetes.  Using a managed platform for running containers can help with avoiding pitfalls when supplying secrets, eg 
tokens to containers, by storing these in an encrypted vault.  Of course this assumes that the managed platform is then properly
secured!


### Build instructions (podman or docker)

podman is recommended as it makes it easy to run without root permissions (Nothing here requires root) and can easily be 
scheduled using systemd.

These commands will get the source code, download the aws cli archive, and run podman build.  The container file will install the awscli inside the container.  You may modify the container to download the awscli, but this means you need to maintain the download link inside the Container file and you need to install curl, which can be avoided.  For example downloading it on the build host in stead allows you to use any other way to obtain the zip file if you didn't want to install curl for some reason.


```bash
git clone https://....../route53-dyndns
cd route53-dyndns
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
podman build -t route53-dyndns -f Containerfile .
```


### Running the container:

Use a wrapper script to provide the same details as per running it directly, eg

```bash
#!/bin/bash

podman run --rm \
   -e AWS_ACCESS_KEY_ID="TOKEN-ID-GOES-HERE" \
   -e AWS_SECRET_ACCESS_KEY="AWS-ZONEID-GOES-HERE" \
   route53-dyndns:latest bash update_dns.sh Z1GUEEDNRGQS4W host.my-domain.com
```


## Note: Prerequisites

1. The script needs bash, awscli2, and dnsutils.
    1. dnsutils provide `dig` which is used to directly query the Name servers, bypassing cached answers.
    2. awscli2 is used to apply the update to the DNS record.
        - Refer: https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html
2. The script needs credentials to make changes to the record in Route53.
3. When running, provide the fqdn to update, the aws record set id, and the dns zone
    - The zone to update is often simply the fqdn without the record name.  But due to nested zones, sub-delegated SOAs, 
and sub-domains, it can be more complex than this.


### Creating credentials for the script.

It is not recommended to run this script with a root account.  It only needs to apply a change to the specific zone.

To create a set of credenails, follow this process.

1. Create an AWS IAM role that is allowed to change DNS record sets in Route53.  See sample role below.
2. Create an account in AWS IAM.
    - Assign the above role to the account
3. Issue a Token for the account from the IAM console.  Write down the Token ID and Token secret
    - The token secret is only shown once.  If you lose it, delete the credential and issue a new token.
    - Refer: https://docs.aws.amazon.com/eks/latest/userguide/iam-roles-for-service-accounts.html


## Automation
Schedule the script to run via cron or systemd timer, or a Kubernetes Cronjob, or just run it once a day manually.


# Example AWS role to update DNS records.
The following role will allow the token to update records in the specified recordset.  First obtain the AWS Hosted zone ID to fill into this role:

```json
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Action": "ec2:DescribeTags",
            "Resource": "*"
        },
        {
            "Effect": "Allow",
            "Action": "route53:ChangeResourceRecordSets",
            "Resource": "arn:aws:route53:::hostedzone/HOSTED-ZONE-ID"
        }
    ]
}
```

Then create a user, assign the policy (role), and create credentials (tokens) to allow the access.

# Q.E.D
