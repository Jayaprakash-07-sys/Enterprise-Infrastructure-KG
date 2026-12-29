import boto3
import json

from botocore.exceptions import ClientError, BotoCoreError


AWS_REGION = "ap-south-1"


def check_aws_connection():

    try:
        sts = boto3.client(
            "sts",
            region_name=AWS_REGION
        )

        identity = sts.get_caller_identity()

        return {
            "status": "connected",
            "account": identity.get("Account"),
            "arn": identity.get("Arn"),
            "region": AWS_REGION
        }

    except (ClientError, BotoCoreError) as error:

        return {
            "status": "error",
            "message": str(error)
        }


def get_cloudwatch_alarms():

    try:
        cloudwatch = boto3.client(
            "cloudwatch",
            region_name=AWS_REGION
        )

        response = cloudwatch.describe_alarms(
            MaxRecords=20
        )

        return {
            "status": "success",
            "alarms": response.get(
                "MetricAlarms", []
            )
        }

    except (ClientError, BotoCoreError) as error:

        return {
            "status": "error",
            "message": str(error)
        }


def get_ec2_instances():

    try:
        ec2 = boto3.client(
            "ec2",
            region_name=AWS_REGION
        )

        response = ec2.describe_instances()

        instances = []

        for reservation in response.get(
            "Reservations", []
        ):

            for instance in reservation.get(
                "Instances", []
            ):

                instances.append({
                    "instance_id": instance.get("InstanceId"),
                    "state": instance.get(
                        "State", {}
                    ).get("Name"),
                    "instance_type": instance.get(
                        "InstanceType"
                    )
                })

        return {
            "status": "success",
            "instances": instances
        }

    except (ClientError, BotoCoreError) as error:

        return {
            "status": "error",
            "message": str(error)
        }


if __name__ == "__main__":

    result = {
        "aws_connection": check_aws_connection(),
        "cloudwatch": get_cloudwatch_alarms(),
        "ec2": get_ec2_instances()
    }

    print(json.dumps(result, indent=4, default=str))