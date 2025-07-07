# route53-dyndns

Use Route53 as a DynDNS service  

To update DNS with the current break-out IP, run the script:  


```bash
zoneid="AWSONEIDGOESHERE"
fqdn="example.somewhere.com"
zone="somewhere.com"               # Usually the same as the fqdn without the host part (or parts)
./update_ip.sh "$zoneid" "$fqdn" "$zone"
```


## Note: Prerequisites
1. Create an AWS AMI user and create a credential set for it (AWS Command line type)
2. Grant it access to update Route 53 Zone items
3. Issue a Token for the account.  Write down the Token ID and Token secret
4. Install AWS CLI
- `dnf install awscli2`
   or
- `apt install awscli2`
5. Set up access/credentials for the AWS cli using the info from Step #3 above.
- `aws configure`


## Automation
Schedule the script to run via cron or systemd timer.

## Access Credentials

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

