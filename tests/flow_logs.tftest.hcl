# Plan-only flow log destination test for terraform-aws-truefoundry-network.
# Uses mock_provider so no AWS credentials are required.

mock_provider "aws" {
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }

  mock_resource "aws_s3_bucket" {
    defaults = {
      arn = "arn:aws:s3:::test-vpc-flow-log"
    }
  }
}

variables {
  cluster_name          = "test"
  aws_account_id        = "123456789012"
  aws_region            = "us-east-1"
  azs                   = ["us-east-1a", "us-east-1b", "us-east-1c"]
  vpc_cidr              = "10.0.0.0/16"
  private_subnets_cidrs = ["10.0.0.0/20"]
  public_subnets_cidrs  = ["10.0.128.0/20"]
  flow_logs_enable      = true
}

run "module_bucket_by_default" {
  command = plan

  assert {
    condition     = length(module.vpc_flow_logs_bucket) == 1
    error_message = "the module's flow log bucket should be created"
  }

  assert {
    condition     = module.aws-vpc-module[0].vpc_flow_log_destination_arn == "arn:aws:s3:::test-vpc-flow-log"
    error_message = "flow logs should be sent to the module's bucket"
  }
}

run "external_destination" {
  command = plan

  variables {
    flow_logs_destination_arn = "arn:aws:s3:::tfy-us-east-1-444372542691-vpc-flow-logs/test"
  }

  assert {
    condition     = module.aws-vpc-module[0].vpc_flow_log_destination_arn == "arn:aws:s3:::tfy-us-east-1-444372542691-vpc-flow-logs/test"
    error_message = "flow logs should be sent to flow_logs_destination_arn"
  }

  assert {
    condition     = length(module.vpc_flow_logs_bucket) == 0
    error_message = "the module's flow log bucket should not be created when an external destination is set"
  }

  assert {
    condition     = length(data.aws_iam_policy_document.flow_logs_bucket_policy) == 0
    error_message = "no bucket policy should be built for an external destination"
  }
}

run "rejects_non_s3_destination" {
  command = plan

  variables {
    flow_logs_destination_arn = "arn:aws:logs:us-east-1:123456789012:log-group:flow"
  }

  expect_failures = [var.flow_logs_destination_arn]
}
