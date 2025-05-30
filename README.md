# route53-dyndns

Use Route53 as a DynDNS service  

To update DNS with the current break-out IP, run the script:  


```bash
zoneid="AWSONEIDGOESHERE"
fqdn="example.somewhere.com"
./update_ip.sh "$zoneid" "$fqdn"
```


## Note: Prerequisites
1. Create an AWS AMI user and create a credential set for it (AWS Command line type)
2. Grant it access to update Route 53 Zone items
3. Install AWS CLI
- `dnf install awscli2`
   or
- `apt install awscli2`
4. Set up access/credentials for the AWS cli
- `aws configure`


## Automation
Schedule the script to run via cron or systemd timer.
