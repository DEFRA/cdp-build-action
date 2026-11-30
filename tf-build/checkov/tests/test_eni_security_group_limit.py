import pytest

from checkov.common.models.enums import CheckResult

from policies.eni_security_group_limit import EniSecurityGroupLimit, MAX_SECURITY_GROUPS


def run_check(resource_type, conf):
    policy = EniSecurityGroupLimit()
    policy.entity_type = resource_type

    return policy.scan_resource_conf(conf)


def security_groups(count):
    return [[f"sg-{i}" for i in range(count)]]


def limit_test_cases(resource_type, attribute_path):
    cases = []

    for count in (
            MAX_SECURITY_GROUPS - 1,
            MAX_SECURITY_GROUPS,
            MAX_SECURITY_GROUPS + 1,
    ):
        value = security_groups(count)

        conf = {}
        current = conf

        for key in attribute_path[:-1]:
            current[key] = [{}]
            current = current[key][0]

        current[attribute_path[-1]] = value

        expected = (
            CheckResult.PASSED
            if count <= MAX_SECURITY_GROUPS
            else CheckResult.FAILED
        )

        cases.append((resource_type, conf, expected))

    return cases

@pytest.mark.parametrize(
    "resource_type, conf, expected",
    [
        *limit_test_cases(
            "aws_opensearch_domain",
            ("vpc_options", "security_group_ids"),
        ),
        *limit_test_cases("aws_lb", ("security_groups",)),
        *limit_test_cases(
            "aws_lambda_function",
            ("vpc_config", "security_group_ids"),
        ),
        *limit_test_cases(
            "aws_ecs_service",
            ("network_configuration", "security_groups"),
        ),
    ],
)
def test_security_group_limit(resource_type, conf, expected):
    assert run_check(resource_type, conf) == expected
