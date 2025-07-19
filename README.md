# route53-dyndns

Use Route53 as a DynDNS service, on your own domain, and avoid dyn-dns service charges.

## Running directly:
To update DNS with the detected break-out IP, Create the below 6 line wrapper script to supply the details to the update script.


```bash
AWS_ACCESS_KEY_ID="TOKEN-ID-GOES-HERE"         # AWS CLI needs this to authenticate
AWS_SECRET_ACCESS_KEY="SECRET-TOKEN"           # AWS CLI needs this to authenticate
zoneid="AWS-ZONEID-GOES-HERE"                  # The Zone (resource) ID from AWS to update
fqdn="host.my-domain.com"                      # The DNS record to update.
dnszone="my-domain.com"                        # Authorotative DNS Domain. (Optional) Usually the same as the fqdn without 
                                               #  the host part (or parts)
bash update_dns.sh "$zoneid" "$fqdn" [ "$dnszone" ]
```

### Note: Optional DNS Zone
If the optional DNS Zone is omitted, the script will assume it is the same as the fqdn, minus the part up to the first `.`

### Note: Secret Token.
The secret token should be guarded as it can make changes to the specified DNS zone.  Make sure the script is properly secured 
on a host with good access control.

## Running in an OCI container

A sample OCI container (Podman/Docker) Container file is provided.  It can be used as contained environment to run the script, eg 
on Kubernetes.  Using a managed platform for running containers can help with avoiding pitfalls when supplying secrets, eg 
tokens to containers, by storing these in an encrypted vault.  Of course this assumes that the managed platform is then properly
secured!


### Build instructions (podman or docker)

podman is recommended as it makes it easy to run without root permissions (Nothing here requires root) and can easily be 
scheduled using systemd.


```bash
git clone https://....../route53-dyndns
cd route53-dyndns
podman build -t route53-dyndns -f Containerfile .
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

1. Create a role that is allowed to change DNS record sets in Route53.  See sample role below.
2. Create an account in AWS IAM.
3. Issue a Token for the account.  Write down the Token ID and Token secret
    - The token secret is only shown once.  If you lose it, delete the credential and issue a new token.
    - Assign the role created in #1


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

Then create a user, assign the policy, and create credentials (tokens) to allow the access.

