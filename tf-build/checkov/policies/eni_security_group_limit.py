from __future__ import annotations

from typing import Any

from checkov.common.models.enums import CheckCategories, CheckResult
from checkov.terraform.checks.resource.base_resource_check import BaseResourceCheck


MAX_SECURITY_GROUPS = 1


# Each resource type maps to one or more paths to its security group lists.
#
# A path can traverse nested Terraform blocks. Lists of blocks are handled
# automatically, and each block's security group list is checked separately.
SECURITY_GROUP_PATHS: dict[str, tuple[tuple[str, ...], ...]] = {
    # EC2 and networking
    "aws_network_interface": (("security_groups",),),
    "aws_instance": (("vpc_security_group_ids",),),
    "aws_launch_configuration": (("security_groups",),),
    "aws_launch_template": (
        ("vpc_security_group_ids",),
        ("network_interfaces", "security_groups"),
    ),
    "aws_lb": (("security_groups",),),
    "aws_elb": (("security_groups",),),
    "aws_efs_mount_target": (("security_groups",),),
    "aws_vpc_endpoint": (("security_group_ids",),),
    "aws_ec2_instance_connect_endpoint": (("security_group_ids",),),
    # Containers and serverless
    "aws_lambda_function": (("vpc_config", "security_group_ids"),),
    "aws_ecs_service": (("network_configuration", "security_groups"),),
    "aws_eks_cluster": (("vpc_config", "security_group_ids"),),
    "aws_app_runner_vpc_connector": (("security_groups",),),
    # Databases and data services
    "aws_db_instance": (("vpc_security_group_ids",),),
    "aws_db_proxy": (("vpc_security_group_ids",),),
    "aws_rds_cluster": (("vpc_security_group_ids",),),
    "aws_redshift_cluster": (("vpc_security_group_ids",),),
    "aws_redshiftserverless_workgroup": (("security_group_ids",),),
    "aws_elasticache_cluster": (("security_group_ids",),),
    "aws_elasticache_replication_group": (("security_group_ids",),),
    "aws_memorydb_cluster": (("security_group_ids",),),
    "aws_opensearch_domain": (("vpc_options", "security_group_ids"),),
    "aws_msk_cluster": (("broker_node_group_info", "security_groups"),),
    "aws_dms_replication_instance": (("vpc_security_group_ids",),),
    "aws_mq_broker": (("security_groups",),),
    "aws_neptune_cluster": (("vpc_security_group_ids",),),
    "aws_docdb_cluster": (("vpc_security_group_ids",),),
    # Other managed services
    "aws_codebuild_project": (("vpc_config", "security_group_ids"),),
    "aws_batch_compute_environment": (("compute_resources", "security_group_ids"),),
    "aws_transfer_server": (("endpoint_details", "security_group_ids"),),
    "aws_sagemaker_notebook_instance": (("security_groups",),),
    "aws_sagemaker_domain": (("vpc_config", "security_group_ids"),),
}


def values_at_path(
    conf: dict[str, Any],
    path: tuple[str, ...],
) -> list[Any]:
    """
    Retrieve values at a nested path in Checkov's Terraform resource
    configuration.

    Terraform blocks are represented as lists of dictionaries, so this
    traverses all blocks rather than assuming there is only one.
    """
    current: list[Any] = [conf]

    for key in path:
        next_values: list[Any] = []

        for value in current:
            candidates = value if isinstance(value, list) else [value]

            for candidate in candidates:
                if isinstance(candidate, dict) and key in candidate:
                    next_values.append(candidate[key])

        current = next_values

    return current


def normalise_security_groups(value: Any) -> list[Any]:
    """
    Normalise Checkov's list-wrapped Terraform attribute representation.

    For example:
        ["sg-1", "sg-2"]       -> ["sg-1", "sg-2"]
        [["sg-1", "sg-2"]]     -> ["sg-1", "sg-2"]
    """
    while isinstance(value, list) and len(value) == 1 and isinstance(value[0], list):
        value = value[0]

    if value is None:
        return []

    if isinstance(value, list):
        return value

    return [value]


class EniSecurityGroupLimit(BaseResourceCheck):
    def __init__(self) -> None:
        name = "Ensure no more than 5 security groups are attached to an ENI"
        check_id = "CKV_AWS_CDP_001"
        categories = (CheckCategories.NETWORKING,)

        super().__init__(
            name=name,
            id=check_id,
            categories=categories,
            supported_resources=tuple(SECURITY_GROUP_PATHS.keys()),
        )

    def scan_resource_conf(
        self,
        conf: dict[str, Any],
    ) -> CheckResult:

        resource_type = self.entity_type

        paths = SECURITY_GROUP_PATHS.get(resource_type, ())

        for path in paths:
            attribute_values = values_at_path(conf, path)

            for attribute_value in attribute_values:
                security_groups = normalise_security_groups(attribute_value)

                count = len(security_groups)

                if count > MAX_SECURITY_GROUPS:
                    attribute_name = ".".join(path)

                    self.details.append(f"{resource_type}: {attribute_name} contains {count} security groups; maximum is {MAX_SECURITY_GROUPS}.")

                    return CheckResult.FAILED

        return CheckResult.PASSED


check = EniSecurityGroupLimit()
